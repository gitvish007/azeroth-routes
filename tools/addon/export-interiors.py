"""Rebuild the renderer's .mesh inputs from WotLK navigation tiles and the add-on.

Usage: python3 tools/addon/export-interiors.py PATH_TO_MMAPS OUTPUT_DIR --lua lua5.1

geometry-selection.json pins the Elwynsiaa/data revision and the original
floor selections used to build IndoorPaths.lua. Each floor stores a bit set
of polygon indices into its map's sorted tiles, starting at zero. This keeps
the original elevation and encounter grouping without rerunning the routing
build. The source checksums guard against interpreting indices in a new order.
"""
import argparse
import base64
import hashlib
import json
from pathlib import Path
import struct
import subprocess
from tempfile import TemporaryDirectory
import zlib


TOOLS = Path(__file__).resolve().parent
ROOT = TOOLS.parents[1]
VERTEX = struct.Struct('<3f')
POLYGON = struct.Struct('<4x6H12xHBx')  # dtPoly: six vertex IDs, flags, count
FACE = struct.Struct('<19f')  # six (u, v, elevation) triples and material


def atlas(lua):
    """Read positions, including every location the renderer must keep visible."""
    source = """
        dofile("AzerothRoutes/InteriorData.lua")
        dofile("AzerothRoutes/IndoorPaths.lua")
        for id, m in pairs(AzerothRouteInteriors) do
            for fi, f in ipairs(m.floors) do
                print(id, fi, f.west, f.north, f.size)
                if f.entry then print(id, fi, f.entry[1], f.entry[2]) end
                for _, b in ipairs(f.bosses) do print(id, fi, b[3], b[4]) end
            end
            local nodes = AzerothRouteLoadIndoorPaths(id).nodes
            for i = 1, #nodes, 3 do print(id, nodes[i], nodes[i+1], nodes[i+2]) end
        end
    """
    output = subprocess.check_output([lua, '-'], input=source, cwd=ROOT, text=True)
    floors = {}
    for line in output.splitlines():
        mid, fi, *values = line.split()
        key = int(mid), int(fi)
        if len(values) == 3:
            floors[key] = tuple(map(float, values)), []
        else:
            floors[key][1].append(tuple(map(float, values)))
    return floors


def read_tiles(directory, mid, selection):
    # Each source has a 20-byte MMapTileHeader, a 100-byte dtMeshHeader,
    # an array of XYZ vertices, then an array of fixed-size Detour polygons.
    digest = hashlib.sha256()
    tiles = []
    for path in sorted(directory.glob(f'{mid:03d}*.mmtile')):
        data = path.read_bytes()
        digest.update(data)
        tiles.append(data)
    if digest.hexdigest() != selection['tiles_sha256']:
        raise SystemExit(f'Missing or mismatched navigation tiles for map {mid} in {directory}')
    count = sum(struct.unpack_from('<I', tile, 44)[0] for tile in tiles)
    if count != selection['polygons']:
        raise SystemExit(f'Unexpected polygon count for map {mid}')
    return tiles


def faces(tiles, mask, projection):
    west, north, size = projection
    index = 0
    for tile in tiles:
        count, nverts = struct.unpack_from('<II', tile, 44)
        offset = 120 + nverts * VERTEX.size
        for i in range(count):
            k = index + i
            if not mask[k // 8] & (1 << (k % 8)):
                continue
            *ids, flags, used = POLYGON.unpack_from(tile, offset + i * POLYGON.size)
            # Detour stores horizontal coordinates as X and Z. Duplicate
            # the first corner to pad triangular and other short polygons.
            face = []
            for vertex in ids[:used] + [ids[0]] * (6 - used):
                x, elevation, z = VERTEX.unpack_from(tile, 120 + vertex * VERTEX.size)
                face.extend(((west - x) / size, (north - z) / size, elevation))
            yield FACE.pack(*face, flags)
        index += count


def export(args, output):
    maps = json.loads((TOOLS / 'data' / 'geometry-selection.json').read_text())['maps']
    floors = atlas(args.lua)
    expected = {(int(m), i + 1) for m, s in maps.items() for i in range(len(s['floors']))}
    if expected != floors.keys():
        raise SystemExit('Floor selections and InteriorData.lua disagree')
    for mid, selection in maps.items():
        mid = int(mid)
        tiles = read_tiles(args.mmaps, mid, selection)
        for fi, packed in enumerate(selection['floors'], 1):
            mask = zlib.decompress(base64.b64decode(packed, validate=True))
            if len(mask) != (selection['polygons'] + 7) // 8:
                raise SystemExit(f'Invalid polygon mask for {mid}-{fi}')
            projection, points = floors[mid, fi]
            data = b''.join(faces(tiles, mask, projection))
            with (output / f'{mid}-{fi}.mesh').open('wb') as stream:
                stream.write(struct.pack('<iifi', mid, fi, projection[2], len(data) // FACE.size))
                stream.write(data)
                stream.write(struct.pack('<i', len(points)))
                for point in points:
                    stream.write(struct.pack('<ff', *point))
    return len(floors)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('mmaps', type=Path)
    parser.add_argument('output', type=Path)
    parser.add_argument('--lua', default='lua5.1', help='Lua 5.1 executable')
    args = parser.parse_args()
    args.output.mkdir(parents=True, exist_ok=True)
    # A bad source file must not leave a half-updated set of floor plans.
    with TemporaryDirectory(dir=args.output) as temp:
        count = export(args, Path(temp))
        for path in Path(temp).glob('*.mesh'):
            path.replace(args.output / path.name)
    print(f'Exported {count} floor meshes to {args.output}')


if __name__ == '__main__':
    main()
