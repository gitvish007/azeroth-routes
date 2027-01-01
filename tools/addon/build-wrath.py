"""Prepare north-up Wrath plans from 3.3.5a navigation tiles, DBCs and encounter data."""

import argparse
import hashlib
import json
import math
import struct
import subprocess
from collections import defaultdict
from pathlib import Path

import numpy as np
import wrath_dungeons as dungeons
import wrath_loot as loot
import wrath_raids as raids
from PIL import Image, ImageDraw
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components, dijkstra
from scipy.spatial import cKDTree

entries = {}
optional = set()
hints = {}
notes = {}
extra = {}
catalog = {}
for source, data in [(raids, loot.RAID), (dungeons, loot.DUNGEON)]:
    entries.update(source.ENTRIES)
    optional.update(source.OPTIONAL)
    hints.update(source.HINTS)
    notes.update(source.NOTES)
    extra.update(source.EXTRA)
    for name, bosses in data.items():
        # Match by the set of primary encounter IDs, independent of raid order.
        keys = {ids[0] for _, ids in bosses}
        (mid,) = [
            key
            for key, plans in source.FLOORS.items()
            if {npc for _, locations in plans for npc, _ in locations} == keys
        ]
        byid = {ids[0]: (title, ids) for title, ids in bosses}
        floors = []
        for label, locations in source.FLOORS[mid]:
            rows = []
            for npc, point in locations:
                title, ids = byid.pop(npc)
                rows.append((ids + tuple(extra.get(npc, ())), title, hints.get(npc, ""), point))
            floors.append((label, rows))
        assert not byid, byid
        catalog[mid] = (name, floors)


def portal(m, f):
    return project(entries[m]) if f == 0 else None


def pos(m, b):
    return project(b[3])


def anchors(m):
    # Include corridors to transfer landings in the displayed area. Keep
    # these connectors separate from the walking graph.
    if m == 603:
        return {
            0: [notes[m]["scrapyard_antechamber"][0]],
            1: [notes[m]["scrapyard_antechamber"][1], notes[m]["kologarn_bridge"][0]],
            2: [
                notes[m]["tram_call_buttons"][0],
                notes[m]["keepers_gate"],
                notes[m]["kologarn_bridge"][1],
            ],
            3: [notes[m]["tram_call_buttons"][1]],
            4: [(1810, 175, 349)],
        }
    if m == 631:
        n = notes[m]
        return {
            0: [n["lady_lift"][0]],
            1: [n["teleporters"]["Rampart of Skulls"], n["dock_alliance"], n["dock_horde"]],
            2: [n["spire_portal"][0], n["gunship_victory"]],
            3: [n["spire_portal"][1], n["frozen_throne"][0]],
            5: [n["frostwing_lift"][0]],
            6: [n["frostwing_lift"][1]],
        }
    if m == 649:
        return {1: [notes[m]["floor_collapse"][1]]}
    return {}


def projections(directory):
    wdm = {}

    def dbcread(name, fmt):
        data = (directory / (name + ".dbc")).read_bytes()
        _, n, c, b, t = struct.unpack_from("<4s4I", data)
        for row in struct.iter_unpack("<" + fmt, data[20 : 20 + b * n]):
            yield row, data[-t:]

    for (area, m, zone, idx, west, east, north, south, *_), strings in dbcread("WorldMapArea", "4I4f3i"):
        if m in catalog:
            name = strings[idx:].split(b"\0")[0].decode()
            bounds = {}
            if west > east and north > south:
                bounds[0] = (west, north, west - east, north - south)
            wdm[m] = (name, bounds)
    for (_, m, level, east, west, south, north, _), _s in dbcread("DungeonMap", "3I4fI"):
        if m in wdm and west > east and north > south:
            wdm[m][1][level] = (west, north, west - east, north - south)
    return wdm


def project(p):
    return np.array([p[1], p[0], p[2]])


def mesh(m, mmaps):
    """Join Detour polygons on the same tile and matching ports across tiles."""
    flags = []
    polies = []
    edges = []
    port = defaultdict(list)
    digest = hashlib.sha256()
    for tile in sorted(mmaps.glob("%03d*.mmtile" % m)):
        raw = tile.read_bytes()
        digest.update(raw)
        h = struct.unpack_from("<15i10f", raw, 20)
        n, hv = h[6:8]
        assert h[1] == 7
        vs = np.frombuffer(raw, "<f4", count=hv * 3, offset=120).reshape(hv, 3)[:, [0, 2, 1]]
        dt = np.dtype(
            [
                ("link", "<i4"),
                ("verts", "<u2", (6,)),
                ("near", "<u2", (6,)),
                ("flags", "<u2"),
                ("count", "u1"),
                ("area", "u1"),
            ]
        )
        ar = np.frombuffer(raw, dt, count=n, offset=120 + 12 * hv)
        idx = np.arange(n) + sum(len(o) for o in polies)
        points = vs[
            np.where(np.arange(6)[None, :] < ar["count"][:, None], ar["verts"], ar["verts"][:, 0:1])
        ]
        polies.append(points)
        flags.append(ar["flags"])
        i, j = np.where((ar["near"] > 0) & (ar["near"] < 32768))
        edges.append(np.column_stack((idx[i], idx[0] + ar["near"][i, j] - 1)))
        for i, j in zip(*np.where(ar["near"] >= 32768)):
            a, b = points[i, j], points[i, (j + 1) % int(ar["count"][i])]
            k = 0 if abs(a[0] - b[0]) < 0.05 else 1
            lo, hi = sorted((a[1 - k], b[1 - k]))
            port[k, round(float(a[k]))].append((lo, hi, idx[i], float((a[2] + b[2]) / 2)))
    # Platforms built by scripts have no walkable terrain in the static tiles.
    # Represent only the open arena surface, keeping it separate from other layers.
    platforms = {
        616: (754.255, 1301.72, 266.17, 54),
        649: (563.673, 139.571, 394, 61),
        631: (503.628, -2124.655, 840.857, 41),
    }
    if m in platforms:
        x, y, z, r = platforms[m]
        count = 24
        start = sum(len(p) for p in polies)
        index = np.arange(start, start + count)
        angles = np.arange(count) * 2 * np.pi / count
        inner = np.tile([y, x, z], (count, 1))
        for layer, radius in enumerate(np.linspace(r / 5, r, 5)):
            outer = np.stack(
                [y + radius * np.cos(angles), x + radius * np.sin(angles), np.full(count, z)], axis=1
            )
            polies.append(
                np.stack(
                    [inner, outer, np.roll(outer, 1, axis=0), np.roll(inner, 1, axis=0), inner, inner],
                    axis=1,
                )
            )
            flags.append(np.ones(count, dtype=int))
            for j in [-1, 1]:
                edges.append(np.column_stack((index, np.roll(index, j))))
            if layer:
                edges.extend(
                    [np.column_stack((index - count, index)), np.column_stack((index, index - count))]
                )
            index = index + count
            inner = outer
    allpts = np.concatenate(polies)
    uniq = ~(allpts[:, 1:, :] == allpts[:, :1, :]).all(axis=2)
    center = (allpts[:, 0, :] + (allpts[:, 1:, :] * uniq[:, :, None]).sum(axis=1)) / (
        1 + uniq.sum(axis=1)[:, None]
    )
    linked = []
    for group in port.values():
        group.sort()
        for i, (lo, hi, j, z) in enumerate(group):
            for k in range(i + 1, len(group)):
                a, b, l, h = group[k]
                if a >= hi - 0.03:
                    break
                if abs(z - h) < 3.2 and j != l:
                    linked.extend(((j, l), (l, j)))
    if linked:
        edges.append(np.array(linked))
    a, b = np.concatenate(edges).T
    flags = np.concatenate(flags)
    usable = flags != 4

    keep = usable[a] & usable[b]
    a, b = a[keep], b[keep]
    delta = center[a] - center[b]
    delta[:, 2] *= 1.3
    graph = coo_matrix((np.linalg.norm(delta, axis=1), (a, b)), shape=(len(center), len(center))).tocsr()
    return allpts, center, graph, flags, digest.digest()


def inputs(m, mmaps, tiles):
    """Assign surfaces to plans by cost and elevation, retaining corridors between landmarks."""
    name, floors = catalog[m]
    ps, c, g, flags, digest = mesh(m, mmaps)
    tiles.update(digest)
    n, labels = connected_components(g, directed=False)
    counts = np.bincount(labels)
    # Use encounter and entrance elevations to distinguish stacked floors.
    factor = [1, 1, 2.2]
    tree = cKDTree(c * factor)
    seeds = []
    floorIdx = []
    entries = []
    for fi, (title, bosses) in enumerate(floors):
        e = portal(m, fi)
        entries.append(e)
        pp = [pos(m, boss) for boss in bosses] + ([e] if e is not None else [])
        for point in pp:
            dist, near = tree.query(point * factor, k=min(len(c), 60))
            score = (
                dist + np.where(counts[labels[near]] < 16, 14, 0) + np.where(flags[near] == 4, 1e6, 0)
            )
            best = near[np.argmin(score)]
            seeds.append(best)
            floorIdx.append(fi)

    distances, pred = dijkstra(g, indices=seeds, directed=False, return_predecessors=True)
    seedPos = c[seeds]
    # Nearby disconnected walkways (including lifts) belong to the closest floor.
    direct = np.linalg.norm((c[None, :, :] - seedPos[:, None, :]) * [1, 1, 4], axis=2)
    dist = np.where(np.isfinite(distances), distances, direct * 1.5 + 28)
    floorIdx = np.array(floorIdx)
    layerDist = np.stack([dist[floorIdx == fi].min(axis=0) for fi in range(len(floors))])
    owner = layerDist.argmin(axis=0)
    attached = counts[labels] >= 8
    idx = 0
    masks = []
    regions = []
    endpoint = {}
    spawn = {}
    for fi, (title, bosses) in enumerate(floors):
        points = np.array([pos(m, boss) for boss in bosses])
        ent = entries[fi]
        seedsHere = list(range(idx, idx + len(points)))
        entrance = idx + len(points) if ent is not None else None
        idx += len(points) + int(ent is not None)
        endpoint[fi] = [seeds[q] for q in seedsHere]
        if ent is not None:
            spawn[fi] = seeds[entrance]
        allpoints = points if ent is None else np.vstack([points, ent])
        xyz = allpoints[:, :3]
        low = xyz.min(axis=0)
        high = xyz.max(axis=0)
        border = max(100, min(170, np.max(high[:2] - low[:2]) * 0.20))
        extent = (np.abs(c[:, :2] - (low[:2] + high[:2]) / 2) < (high[:2] - low[:2]) / 2 + border).all(
            axis=1
        )
        cutoff = 75 if len(floors) > 1 else 130
        matchZ = (c[:, 2] >= low[2] - cutoff) & (c[:, 2] <= high[2] + cutoff)
        chosen = (owner == fi) & extent & matchZ & attached
        plausible = np.isin(labels, labels[np.array(seeds)[floorIdx == fi]])
        chosen &= plausible | (layerDist[fi] < 48)
        chosen |= (owner == fi) & extent & matchZ & (flags == 8) & (layerDist[fi] < 90)
        chosen[np.array(seeds)[floorIdx == fi]] = True
        # Include the entire walkable connector where the two room crops meet.
        prev = entrance
        for bi, boss in enumerate(bosses):
            this = seedsHere[bi]
            if prev is not None and np.isfinite(distances[prev, seeds[this]]):
                chain = [seeds[this]]
                while chain[-1] != seeds[prev] and len(chain) < 2000:
                    link = pred[prev, chain[-1]]
                    if link < 0:
                        break
                    chain.append(link)
                if len(chain) > 2:
                    chosen[chain] = True
                    chosen[g[chain].indices] = True
            if boss[0][0] not in optional:
                prev = this
        # Keep intermediate connectors near the actual route even when the boss
        # on the far end belongs to another plan.
        for start, end in zip(range(len(seeds) - 1), range(1, len(seeds))):
            v = seeds[end]
            if np.isfinite(distances[start, v]):
                while v != seeds[start]:
                    if owner[v] == fi:
                        chosen[v] = True
                        chosen[g[v].indices] = True
                    v = pred[start, v]
                    assert v >= 0
        # Follow the mesh to the departure/arrival point of each scripted transfer.
        for p in anchors(m).get(fi, []):
            d = np.linalg.norm((c - project(p)) * factor, axis=1)
            local = np.where(plausible, d, np.inf).argmin()
            idx0 = min(seedsHere, key=lambda idx: distances[idx, local])
            if not np.isfinite(distances[idx0, local]):
                continue
            v = local
            while v != seeds[idx0]:
                chosen[v] = True
                chosen[g[v].indices] = True
                owner[v] = fi
                layerDist[fi, v] = 0
                v = pred[idx0, v]
                assert v >= 0
        ground = c[chosen, :2]
        pts = np.vstack((ground, xyz[:, :2]))
        left = pts.max(axis=0)
        right = pts.min(axis=0)
        size = max(72, (left - right).max() * 1.12)
        corner = (left + right) / 2 + size / 2

        masks.append(chosen)
        regions.append([*np.round(corner, 3), round(float(size), 3)])
    return (
        ps,
        c,
        g,
        flags,
        labels,
        np.array(regions),
        np.array(masks),
        layerDist,
        owner,
        endpoint,
        spawn,
        seeds,
        distances,
        pred,
    )


def connections(m, c, labels, shown, targets, entrances):
    required = [v for team in targets.values() for v in team] + list(entrances.values())
    parents = {labels[v]: labels[v] for v in required}
    gaps = []
    transfers = []

    def join(a, b, edges):
        x, y = parents[labels[a]], parents[labels[b]]
        if x == y:
            return
        for k, v in parents.items():
            if v == y:
                parents[k] = x
        edges.append((a, b))

    def nearest(p):
        match = shown & np.isin(labels, list(parents))
        return np.where(match, np.linalg.norm((c - project(p)) * [1, 1, 2], axis=1), np.inf).argmin()

    transfers_by_map = {
        533: ["sapphiron"],
        603: ["tram_call_buttons", "scrapyard_antechamber"],
        631: ["lady_lift", "spire_portal", "frostwing_lift", "frozen_throne"],
        649: ["floor_collapse"],
    }
    for k in transfers_by_map.get(m, []):
        a, b = notes[m][k]
        if k == "lady_lift":
            b = notes[m]["teleporters"]["Rampart of Skulls"]
        join(nearest(a), nearest(b), transfers)
    if m == 631:
        join(targets[1][0], nearest(notes[m]["gunship_victory"]), transfers)
    if m == 603:
        join(nearest(notes[m]["keepers_gate"]), nearest((1810, 175, 349)), gaps)
        for a, b in [notes[m]["kologarn_bridge"], ((1642.67, -228, 418.43), (1637.07, -266.13, 417.36))]:
            join(nearest(a), nearest(b), gaps)
    # Only connect isolated encounter components as unverified gaps, never as walkable paths.
    candidates = []
    for x in parents:
        a = np.flatnonzero(shown & (labels == x))
        tree = cKDTree(c[a] * [1, 1, 1.5])
        for y in parents:
            if x >= y or parents[x] == parents[y]:
                continue
            b = np.flatnonzero(shown & (labels == y))
            dist, index = tree.query(c[b] * [1, 1, 1.5])
            j = dist.argmin()
            candidates.append((dist[j], a[index[j]], b[j]))
    for _, a, b in sorted(candidates):
        join(a, b, gaps)
    if m in (578, 601):
        for edge in gaps.copy():
            if np.abs(c[edge[0], 2] - c[edge[1], 2]) > 45:
                transfers.append(edge)
                gaps.remove(edge)
    for a, b in transfers + gaps:
        print(
            m,
            "transfer" if (a, b) in transfers else "gap",
            np.rint(c[a]).astype(int),
            np.rint(c[b]).astype(int),
            flush=True,
        )
    return gaps, transfers


def bridge_points(poly, other):
    # Shared edge. Internal tile polygons share 2 exact xy vertices.
    same = [p for p in poly if p in other]
    if len(same) == 2:
        return tuple(same)
    # Cross-tile boundary. The adjacent vertices may not line up vertically.
    best = None
    for i, pp in enumerate(poly):
        px, py = pp
        qx, qy = poly[i - 1]
        if abs(px - qx) > 0.05 and abs(py - qy) > 0.05:
            continue
        k = 0 if abs(px - qx) < 0.05 else 1
        line = pp[k]
        for j, qq in enumerate(other):
            if abs(qq[k] - line) > 0.2 or abs(other[j - 1][k] - line) > 0.2:
                continue
            l1, u1 = sorted((pp[1 - k], poly[i - 1][1 - k]))
            l2, u2 = sorted((qq[1 - k], other[j - 1][1 - k]))
            lo, hi = max(l1, l2), min(u1, u2)
            if hi - lo > 0.01 and (not best or hi - lo > best[0]):
                best = (hi - lo, ((line, lo), (line, hi)) if k == 0 else ((lo, line), (hi, line)))
    if best:
        return best[1]
    raise RuntimeError((same, poly, other))


def corridor(points, spans, tolerance):
    # Douglas-Peucker, additionally validating every shortcut with all
    # intermediate navmesh edge cuts. Keep the corridor's original order.
    if len(points) <= 2:
        return points
    x, y = points[0]
    tx, ty = points[-1]
    dx, dy = tx - x, ty - y
    length = math.hypot(dx, dy) or 1e-8
    err = -1
    cut = None
    prev = -1e-6
    for i in range(1, len(points) - 1):
        px, py = points[i]
        t = max(0, min(1, ((px - x) * dx + (py - y) * dy) / (length * length)))
        miss = math.hypot(px - x - t * dx, py - y - t * dy)
        (ax, ay), (bx, by) = spans[i]
        ax -= x
        ay -= y
        bx -= x
        by -= y
        va = dx * ay - dy * ax
        vb = dx * by - dy * bx
        valid = False
        if (va <= 1e-7 and vb >= -1e-7) or (vb <= 1e-7 and va >= -1e-7):
            if abs(va - vb) > 1e-8:
                u = (ax * by - bx * ay) / (vb - va)
                if prev - 1e-6 <= u <= 1.000001:
                    prev = u
                    valid = True
            else:
                valid = True
        if not valid:
            miss += tolerance + 1
        if miss > err:
            err = miss
            cut = i
    if err <= tolerance:
        return [points[0], points[-1]]
    return corridor(points[: cut + 1], spans[: cut + 1], tolerance)[:-1] + corridor(
        points[cut:], spans[cut:], tolerance
    )


def select(m, geometry):
    """Build a small connected graph from all boss, entrance and transfer paths."""
    ps, c, g, flags, labels, regions, masks, dist, owner, targets, entries, seeds, _, _ = geometry
    shown = masks.any(axis=0)
    level = np.where(shown, np.where(masks, dist, np.inf).argmin(axis=0), -1)

    # Prefer a visible navigation tile at the right height which contains
    # the exact boss/entry when possible, without changing connected regions.
    def polygon(k):
        return list(dict.fromkeys((float(x), float(y)) for x, y, z in ps[k]))

    def inside(point, k):
        x, y = point[:2]
        poly = polygon(k)
        ds = []
        for i, (a, b) in enumerate(poly):
            q, r = poly[i - 1]
            ds.append((x - a) * (r - b) - (y - b) * (q - a))
        return min(ds) > -0.001 or max(ds) < 0.001

    exact = {}

    def relocate(v, f, p):
        ds = np.linalg.norm((c - p) * [1, 1, 2], axis=1)
        selected = np.flatnonzero(
            (labels == labels[v]) & masks[f] & (np.abs(c[:, 2] - p[2]) < 6) & (ds < 32)
        )
        for k in sorted(selected, key=lambda k: ds[k]):
            if inside(p, k) and k not in exact:
                exact[int(k)] = tuple(map(float, p[:2]))
                return int(k)
        return int(v)

    for f, arr in targets.items():
        for j, k in enumerate(arr):
            arr[j] = relocate(k, f, pos(m, catalog[m][1][f][1][j]))
        for k in arr:
            level[k] = f
    for f, k in list(entries.items()):
        entries[f] = relocate(k, f, portal(m, f))
        level[entries[f]] = f
    gaps, transfers = connections(m, c, labels, shown, targets, entries)
    for a, b in transfers + gaps:
        assert labels[a] != labels[b] and shown[a] and shown[b], (m, a, b)
    seeds = sorted(
        set(
            [v for k in targets.values() for v in k]
            + list(entries.values())
            + [u for edge in transfers + gaps for u in edge]
        )
    )
    assert all(shown[v] and flags[v] != 4 for v in seeds), (
        m,
        [k for k in seeds if not shown[k] or flags[k] == 4],
    )
    # Collect an undirected union of paths from every endpoint to every other.
    # Bias towards corridors that fall within an atlas crop, and avoid liquid.
    edges = defaultdict(set)

    def connect(a, b):
        a, b = int(a), int(b)
        assert flags[a] != 4 and flags[b] != 4
        edges[a].add(b)
        edges[b].add(a)

    def trace(end, start, p):
        while start != end:
            nxt = p[end]
            assert nxt >= 0
            connect(end, nxt)
            end = nxt

    rows, cols = g.nonzero()
    assert len(rows) == len(g.data)
    graph = g.copy()
    graph.data *= np.where(shown[rows] & shown[cols], 1, 2.5)
    graph.data *= np.where((flags[rows] == 8) | (flags[cols] == 8), 1.3, 1)
    d, pred = dijkstra(graph, indices=seeds, directed=False, return_predecessors=True)
    for i, start in enumerate(seeds):
        for end in seeds[i + 1 :]:
            if np.isfinite(d[i, end]):
                trace(end, start, pred[i])
    del d, pred
    # Additional side corridors allow the player to leave the optimal path.
    # Stay on displayed surfaces, near a relevant room and at plausible heights.
    mask = shown & (flags == 1) & (np.min(dist, axis=0) < 450)

    sub = graph.copy()
    sub.data[~(shown[rows] & shown[cols])] = 0
    sub.eliminate_zeros()
    candidates = set(seeds) | set(edges)
    for _ in range(min(16, len(seeds) + 2)):
        length, pred, src = dijkstra(
            sub, directed=False, indices=sorted(candidates), return_predecessors=True, min_only=True
        )
        valid = mask & np.isfinite(length)
        if not valid.any():
            break
        far = np.where(valid, length, -1).argmax()
        if length[far] < 60:
            break
        trace(far, src[far], pred)
        candidates.update(edges)
    # Collapse chains of off-display polygons only if they form a verified
    # transition between different atlas floors. Leave other breaks unknown.
    alldisplay = defaultdict(set)
    pending = set()
    for v, items in edges.items():
        if not shown[v]:
            pending.add(v)
            continue
        for w in items:
            if shown[w]:
                alldisplay[v].add(w)
    soft = []
    while pending:
        todo = [pending.pop()]
        ends = set()
        while todo:
            v = todo.pop()
            for w in edges[v]:
                if shown[w]:
                    ends.add(w)
                elif w in pending:
                    pending.remove(w)
                    todo.append(w)
        ends = sorted(ends)
        for i, v in enumerate(ends):
            for w in ends[i + 1 :]:
                if level[v] != level[w]:
                    alldisplay[v].add(w)
                    alldisplay[w].add(v)
                else:
                    soft.append((v, w))
    # A component of hidden polygons where both ends emerge on the same map
    # must never create a straight shortcut. Drop it unless needed for endpoint
    # connectivity, in which case mark the direction only.
    comp = {}
    for s in sorted(set(alldisplay) | set(seeds)):
        if s in comp:
            continue
        todo = [s]
        while todo:
            v = todo.pop()
            if v not in comp:
                comp[v] = s
                todo.extend(alldisplay[v])
    gapdata = list(gaps)
    for v, w in sorted(soft, key=lambda p: np.linalg.norm(c[p[0]] - c[p[1]])):
        if comp[v] == comp[w]:
            continue
        gapdata.append((v, w))
        seeds.extend([v, w])
        a, b = comp[v], comp[w]
        comp = {k: (a if j == b else j) for k, j in comp.items()}
    # Retain branch points and floor boundaries, compress the corridors.
    fixed = set(seeds)
    for v, items in alldisplay.items():
        if len(items) != 2 or any(level[v] != level[w] for w in items):
            fixed.add(v)
    nv = []
    links = []
    ids = {}
    heights = {}

    def node(f, xy):
        assert f >= 0
        u = (regions[f, :2] - xy) / regions[f, 2]
        assert u.min() >= 0 and u.max() <= 1, (m, f, xy, u)
        rec = (int(f + 1), round(float(u[0]), 4), round(float(u[1]), 4))
        nv.append(rec)
        return len(nv)

    def point(v):
        return tuple(map(float, c[v, :2]))

    for v in sorted(fixed):
        ids[v] = node(level[v], point(v))
        heights[ids[v]] = c[v, 2]
    seen = set()
    for start in sorted(fixed):
        for first in sorted(alldisplay[start]):
            if (start, first) in seen:
                continue
            chain = [start, first]
            while chain[-1] not in fixed:
                chain.append(next(iter(alldisplay[chain[-1]] - {chain[-2]})))
            end = chain[-1]
            for i, v in enumerate(chain[1:]):
                seen.add((chain[i], v))
                seen.add((v, chain[i]))
            fi = level[start]
            previous = ids[start]
            if fi == level[end]:
                portals = [bridge_points(polygon(a), polygon(b)) for a, b in zip(chain, chain[1:])]
                points = (
                    [point(start)]
                    + [((x1 + x2) * 0.5, (y1 + y2) * 0.5) for (x1, y1), (x2, y2) in portals]
                    + [point(end)]
                )
                smoothed = corridor(points, [None] + portals + [None], 1.6)
                for xy in smoothed[1:-1]:
                    new = node(fi, xy)
                    links.append((previous, new))
                    previous = new
            links.append((previous, ids[end]))
    # Add one short leg within an individual convex face to an exact waypoint.
    for v in sorted(exact):
        if math.dist(exact[v], point(v)) < 0.15:
            continue
        old = ids[v]
        ids[v] = node(level[v], exact[v])
        links.append((old, ids[v]))
        heights[ids[v]] = c[v, 2]
    for f, arr in targets.items():
        targets[f] = [ids[v] for v in arr]
    for f, k in entries.items():
        entries[f] = ids[k]
    gaps = [(ids[v], ids[w]) for v, w in gapdata]
    transfers = [(ids[v], ids[w]) for v, w in transfers]
    return (nv, links, targets, entries, gaps, transfers), heights


def emit(m, data):
    nodes, links, targets, entries, gaps, transfers = data
    lines = ["    [%d] = { -- %s" % (m, catalog[m][0])]

    def series(key, items, fmt, width):
        if not items:
            return
        lines.append("        " + key + " = [[")
        row = "            "
        for i, values in enumerate(items):
            row += fmt % values + ", "
            if len(row) >= width:
                lines.append(row.rstrip())
                row = "            "
        if row.strip():
            lines.append(row.rstrip())
        lines.append("        ]],")

    series("nodes", nodes, "%d,%.4f,%.4f", 108)
    series("links", links, "%d,%d", 108)
    series("transfers", transfers, "%d,%d", 108)
    series("gaps", gaps, "%d,%d", 108)
    lines.append(
        "        targets = { "
        + ", ".join("[%d]={%s}" % (fi + 1, ",".join(map(str, arr))) for fi, arr in targets.items())
        + " },"
    )
    lines.append(
        "        entries = { " + ", ".join("[%d]=%d" % (fi + 1, v) for fi, v in entries.items()) + " },"
    )
    lines.append("    },")
    return "\n".join(lines)


def surfaces(m, geometry, data, heights, dest, wdm, alts):
    """Write the exact renderer input and pack walkable row spans for runtime use."""
    ps, c, g, flags, _, regions, masks, *_ = geometry
    nodes, links, targets, entry, gaps, transfers = data
    name, floors = catalog[m]
    file, bounds = wdm[m]
    print(m, name, file, list(bounds), len(nodes), len(links), flush=True)
    s = [
        "    [%d] = {name = %s, file = %s, wrath = true, bounds = {"
        % (m, json.dumps(name), json.dumps(file))
    ]
    for k, b in sorted(bounds.items()):
        s.append("        [%d] = {%s}," % (k, ", ".join("%.7g" % v for v in b)))
    native = notes[m]["client_levels"]
    assert len(native) == len(floors)
    client = []
    for level in sorted(set(native)):
        choices = [str(i + 1) for i, l in enumerate(native) if l == level]
        value = choices[0] if len(choices) == 1 else "{" + ",".join(choices) + "}"
        client.append("[%d]=%s" % (level, value))
    s.append("    }, native = {%s}, floors = {" % ", ".join(client))
    terrain = ["AzerothRouteIndoorTerrain[%d] = {" % m]
    variants = {}
    levels = []
    for fi, (label, bosses) in enumerate(floors):
        corner = regions[fi, :2]
        size = regions[fi, 2]

        def normalized(p, corner=corner, size=size):
            return (corner - project(p)[:2]) / size

        s.append(
            "        {name = %s, west = %.3f, north = %.3f, size = %.3f,"
            % (json.dumps(label), *corner, size)
        )
        points = [(x, y) for f, x, y in nodes if f == fi + 1]
        if fi == 0:
            point = normalized(entries[m])
            points.append(point)
            s.append("         entry = {%.4f, %.4f}," % tuple(point))
        s.append("         encounters = [[")
        for bi, (ids, title, hint, xyz) in enumerate(bosses):
            npc = ids[0]
            point = normalized(xyz)
            points.append(point)
            bflags = []
            if npc in optional:
                bflags.append("optional")
            if npc in loot.DUNGEON_HEROIC_ONLY:
                bflags.append("heroic")
            if npc in (23954, 26668, 29307, 36476, 26796, 37215, 37970):
                bflags.append("any")
            if hint:
                bflags.append("access")
            s.append(
                "            %s|%.4f|%.4f|%s|%s|%s"
                % (title, *point, ",".join(map(str, ids)), ",".join(bflags), hint or label)
            )
            for id in ids:
                for alias in alts.get(id, ()):
                    if alias:
                        variants[alias] = id
            target = targets[fi][bi]
            assert (
                nodes[target - 1][0] == fi + 1 and math.dist(nodes[target - 1][1:], point) * size <= 10
            ), (m, title, point, nodes[target - 1])
            matches = []
            for k, h in sorted(heights.items()):
                f, x, y = nodes[k - 1]
                origin = regions[f - 1]
                if math.dist(origin[:2] - origin[2] * np.array([x, y]), project(xyz)[:2]) > 30:
                    continue
                delta = heights[target] - h
                if abs(delta) >= 8:
                    matches.append(str(k if delta > 0 else -k))
            if matches:
                levels.append("@%d|%s" % (npc, ",".join(matches)))
        s.append("         ]]},")
        faces = ps[masks[fi]].astype(float)
        faces[:, :, :2] = (corner - faces[:, :, :2]) / size
        material = flags[masks[fi]]
        packed = np.column_stack((faces.reshape(len(faces), 18), material)).astype("<f4")
        with (dest / "mesh" / ("%d-%d.mesh" % (m, fi + 1))).open("wb") as out:
            out.write(struct.pack("<iifi", m, fi + 1, size, len(faces)))
            out.write(packed.tobytes())
            out.write(struct.pack("<i", len(points)))
            out.write(np.array(points, dtype="<f4").tobytes())
        resolution = max(96, min(224, round(size / 3)))
        footprint = Image.new("L", (resolution, resolution))
        draw = ImageDraw.Draw(footprint)
        for polygon in (faces[material != 4, :, :2] * resolution).astype(int).reshape(-1, 12).tolist():
            draw.polygon(polygon, fill=1)
        for x, y in points:
            draw.point((int(x * resolution), int(y * resolution)), fill=1)
        spans = np.diff(np.pad(np.asarray(footprint), ((0, 0), (1, 1))), axis=1)
        terrain.append("    [[")
        line = ""
        for row in spans:
            line += "".join("%02x" % k for k in np.flatnonzero(row)) + "|"
            if len(line) > 96:
                terrain.append("        " + line)
                line = ""
        if line:
            terrain.append("        " + line)
        terrain.append("    ]],")
    s.append("    }, variants = {%s}}," % (", ".join("[%d]=%d" % kv for kv in sorted(variants.items()))))
    terrain.append("}")
    return s, terrain, levels


def crossing(m, regions, data):
    """Floor boundaries keep both adjacent polygons as fixed nodes. Encode each shared edge in tenths of a yard."""
    nodes, links = data[:2]

    def endpoint(k):
        f, x, y = nodes[k - 1]
        w, n, r = regions[f - 1]
        return f, round((w - x * r) * 10), round((n - y * r) * 10)

    def delta(v):
        assert -3200 <= v < 3200
        a, b = divmod(v + 3200, 80)
        return chr(a + 35) + chr(b + 35)

    result = []
    for a, b in links:
        f, x, y = endpoint(a)
        h, u, v = endpoint(b)
        if h != f:
            result.append("%d %d %d %d %d %d %s%s" % (a, b, f, h, x, y, delta(u - x), delta(v - y)))
    if result:
        return ["AzerothRouteTransitionData[%d] = [===[" % m, *result, "]===]"]
    return []


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("mmaps", type=Path)
    p.add_argument("dbc", type=Path)
    p.add_argument("templates", type=Path)
    p.add_argument("output", type=Path)
    p.add_argument("renderer", type=Path, help="C++ renderer compiled with -DCOMPACT_ATLAS")
    args = p.parse_args()
    dest = args.output
    (dest / "mesh").mkdir(exist_ok=True, parents=True)
    wdm = projections(args.dbc)
    tiles = hashlib.sha256()
    alts = {}
    with args.templates.open() as f:
        for row in f:
            if row.startswith("("):
                n, a, b, c, _ = row[1:].split(",", 4)
                if int(a) or int(b) or int(c):
                    alts[int(n)] = (int(a), int(b), int(c))
    atlas = []
    terrain = []
    paths = []
    levels = []
    lanes = []
    floors = []
    for m in sorted(catalog):
        floors.extend(f"{m}-{i + 1}" for i in range(len(catalog[m][1])))
        geometry = inputs(m, args.mmaps, tiles)
        data, heights = select(m, geometry)
        s, t, l = surfaces(m, geometry, data, heights, dest, wdm, alts)
        atlas += s
        terrain += t
        levels += l
        paths.append(emit(m, data))
        lanes += crossing(m, geometry[5], data)
        del geometry
    content = [
        "-- Generated by tools/addon/build-wrath.py. Terrain, routes and art use the same floor coordinates.",
        "AzerothRouteRegisterInteriors({",
        *atlas,
        "}, [[",
        *levels,
        "]])",
        "AzerothRouteRegisterIndoorPaths({",
        *paths,
        "})",
        *terrain,
        *lanes,
    ]
    # Tile set at Elwynsiaa/data cefe45546e001f7745022479912dd140861a3647.
    if tiles.hexdigest() != "d4e343e59f40013dd0f9897395680b5b09ca21169c26013f53b64f03a5ac0537":
        raise ValueError("Wrath navigation tiles do not match the pinned input")
    subprocess.run([args.renderer.resolve(), dest / "mesh", dest / "art", *sorted(floors)], check=True)
    art = (dest / "art" / "FloorArt.lua").read_text().split("AzerothRouteFloorArt = ", 1)[1]
    content += [
        "local art = " + art.rstrip(),
        "for id, floors in pairs(art) do AzerothRouteFloorArt[id] = floors end",
    ]
    (dest / "WrathData.lua").write_text("\n".join(content) + "\n")


if __name__ == "__main__":
    main()
