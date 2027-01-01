"""Generate the lazy boss item index for WoW 3.3.5a.

Use Python 3 and Lua 5.1 with the pinned data in a local directory.
    python3 tools/addon/build-loot.py /path/to/inputs --lua lua5.1
Place the seven SQL dumps and three client DBC files listed in DIGESTS
in this directory. Only the filtered metadata and icon names ship in the addon.

https://github.com/azerothcore/azerothcore-wotlk/tree/7c830e60a03ba65eb13b4cf6542f3de476f7d049/data/sql/base/db_world
https://github.com/Elwynsiaa/data/tree/cefe45546e001f7745022479912dd140861a3647/dbc
https://www.azerothcore.org/wiki/loot_template
"""
import argparse
from collections import defaultdict
import csv
import hashlib
from pathlib import Path
import struct
import subprocess


ROOT = Path(__file__).resolve().parents[2]
DIGESTS = {
    'creature_template.sql': '0066e4fd35b809986dd325487515087f5a95f4ffe50ea03846c8d8bf5196870a',
    'creature_loot_template.sql': '92ebbddabe4fa8baed2ca553dddf69c061bbdf79831c18da33a5ea526dc347a1',
    'gameobject_template.sql': '5878b10d2ad512f9385be22a44e6f62f45fb59b7cca0187c13a64e2d14c79140',
    'gameobject_loot_template.sql': '348ff855dbfd979030a259fb97f3e969aa48873b50822f6fa3620a2666f4d7bc',
    'reference_loot_template.sql': '0018f3dc7fa45479e05fcc4e0f28d10e49d7d016121e709b66e8d31315c65b25',
    'item_template.sql': 'bd4859be01946ca1521f7896f558f665e1e1d98890757a3df30e717b62768cc6',
    'quest_template.sql': '5dc7e6c92ea6875a5fc68cf5d3e33150e86cda5819a11af0c59217b24c63a37f',
    'CurrencyTypes.dbc': '61ed134510b11f4c010e505d3167240924e4c105839c15c5ec473cbc51f1844d',
    'ItemExtendedCost.dbc': '606622955569b472e9c9de13b352242f5f0ec8d8bda6c0c3667b9d07feffac8a',
    'ItemDisplayInfo.dbc': '42d2c67fb12cb79e1e62fee2839f5f8f8239abe4ecfd45ed6fee1021642d19bc',
}

# Object IDs associated with an encounter, by difficulty. The object template
# maps the chest to its actual loot ID. Loot from alternative events and
# timed/conditional chests is a list of possibilities, never a guaranteed roll.
CHESTS = {
    6906: (123329,),              # Baelog's Chest
    9039: (169243,),              # The Seven
    16059: (181074,),             # Theldren in the Ring of Law
    12018: (179703,),             # Cache of the Firelord
    14321: (179516,),             # Fengus's Chest
    11501: (179564,),             # Gordok Tribute
    22520: (185119,),             # Karazhan Chess Event
    17537: (185168, 185169),      # Vazruden and Nazan
    19218: (184465, 184849),      # The two Gatewatchers unlock the same cache
    19710: (184465, 184849),
    25740: (187892, 188192),      # Ahune
    23576: (186648,), 23574: (187021,), 23578: (186667,), 23577: (186672,),
}
# Generic, level-wide and zone-wide reference pools in this revision. Keep
# encounter references and shared raid drops, including grouped Chance=0 rows.
AMBIENT = set(range(24000, 24107)) | {24722, 30044, 30089, 30105, 30171, 30172, 30330, 34003}
SLOTS = ('', 'Head', 'Neck', 'Shoulder', 'Shirt', 'Chest', 'Waist', 'Legs', 'Feet',
         'Wrist', 'Hands', 'Finger', 'Trinket', 'One-Hand', 'Off Hand', 'Ranged',
         'Back', 'Two-Hand', 'Bag', 'Tabard', 'Chest', 'Main Hand', 'Off Hand',
         'Held In Off-hand', 'Ammo', 'Thrown', 'Ranged', 'Quiver', 'Relic')
WEAPON = {0: 'Axe', 1: 'Axe', 2: 'Bow', 3: 'Gun', 4: 'Mace', 5: 'Mace', 6: 'Polearm',
          7: 'Sword', 8: 'Sword', 10: 'Staff', 13: 'Fist Weapon', 15: 'Dagger',
          18: 'Crossbow', 19: 'Wand'}
ARMOR = {1: 'Cloth', 2: 'Leather', 3: 'Mail', 4: 'Plate', 6: 'Shield', 7: 'Libram',
         8: 'Idol', 9: 'Totem', 10: 'Sigil'}
TYPES = {0: 'Consumable', 1: 'Bag', 3: 'Gem', 6: 'Ammo', 7: 'Trade Goods',
         9: 'Recipe', 10: 'Currency', 11: 'Quiver', 12: 'Quest Item', 13: 'Key'}


def verified(folder, name):
    data = (folder / name).read_bytes()
    if name.endswith('.sql'):
        data = data.replace(b'\r\n', b'\n')
    if hashlib.sha256(data).hexdigest() != DIGESTS[name]:
        raise SystemExit(f'Unexpected input {name}. See the pinned sources in this script.')
    return data


def rows(folder, table):
    for line in verified(folder, table + '.sql').decode('utf-8').splitlines():
        if line.startswith('('):
            yield next(csv.reader([line[1:-2]], quotechar="'", escapechar='\\'))


def icons(folder):
    data = verified(folder, 'ItemDisplayInfo.dbc')
    count, _, stride, size = struct.unpack_from('<4I', data, 4)
    strings = data[-size:]
    out = {}
    for row in range(count):
        display, offset = struct.unpack_from('<I16xI', data, 20 + row * stride)
        if offset:
            name = strings[offset:strings.index(b'\0', offset)].decode('ascii')
            out[display] = name
    return out


def encounters(lua):
    query = """
        dofile("AzerothRoutes/InteriorData.lua")
        for _, map in pairs(AzerothRouteInteriors) do
            for _, floor in ipairs(map.floors) do
                for _, boss in ipairs(floor.bosses) do
                    print(boss.heroic and 1 or 0, table.concat(boss[5], " "))
                end
            end
        end
    """
    data = subprocess.check_output([lua, '-'], input=query, text=True, cwd=ROOT)
    pins = {}
    for line in data.splitlines():
        mode, *npcs = line.split()
        pins[tuple(map(int, npcs))] = mode == '1'
    return pins


def group(folder, source):
    grouped = defaultdict(list)
    for row in rows(folder, source + '_loot_template'):
        # LootMgr resolves signed references by magnitude (e.g. Sartharion 25).
        row[2] = row[2].lstrip('-')
        grouped[int(row[0])].append(row)
    return grouped


def expand(entries, references):
    for row in entries:
        ref = int(row[2])
        if not ref:
            yield row
        elif ref < 1000000 and ref not in AMBIENT:
            if not references[ref]:
                raise ValueError(f'Missing reference {ref}')
            yield from expand(references[ref], references)


def rolls(entries, mode):
    """Keep all competitors, including common items hidden in the UI."""
    groups = defaultdict(list)
    for row in entries:
        if int(row[5]) & mode:
            group_id = int(row[6])
            if group_id:
                groups[group_id].append(row)
            else:
                yield [row]
    for key in sorted(groups):
        yield groups[key]


def weights(pool, taken, items):
    """AzerothCore LootGroup::Roll at default rates, with duplicate caps."""
    explicit, equal = [], []
    had_equal = False
    for row in pool:
        item, ref, chance = int(row[1]), int(row[2]), float(row[3]) / 100
        had_equal |= chance == 0
        if not ref and taken.count(item) >= (1 if int(items[item][12]) else 3):
            continue
        if chance:
            explicit.append((row, chance))
        else:
            equal.append(row)
    total = sum(p for _, p in explicit)
    # If the last equal-weight candidate hit its cap, the remaining
    # explicit entries share its probability in proportion to their weight.
    if had_equal and not equal and total:
        return [(row, p / total) for row, p in explicit]
    left = 1.0
    result = []
    for row, chance in explicit:
        result.append((row, min(left, chance)))
        left = max(0, left - chance)
    return result + [(row, left / len(equal)) for row in equal]


def repeated_rates(draws, items):
    """Probability of seeing each item at least once in overlapping groups."""
    first = draws[0]
    if (all(pool == first for pool in draws)
            and all(float(r[3]) == 0 and int(items[int(r[1])][12]) for r in first)):
        # Uniform gear samples without replacement, e.g. Onyxia's 5 of 34.
        return {int(r[1]): min(len(draws) / len(first), 1) for r in first}
    # For mixed groups a previous win changes the odds on the next draw.
    # Combine paths to the same multiset of wins, including empty rolls.
    states = {(): 1.0}
    for pool in draws:
        following = defaultdict(float)
        for taken, mass in states.items():
            left = 1.0
            for row, chance in weights(pool, taken, items):
                won = tuple(sorted((*taken, int(row[1]))))
                following[won] += mass * chance
                left -= chance
            if left > 0:
                following[taken] += mass * left
        states = following
    rates = defaultdict(float)
    for taken, mass in states.items():
        for item in set(taken):
            rates[item] += mass
    return rates


def drop_rates(entries, references, items, mode=1, repeats=1):
    """Per eligible boss or chest. A reference rolls once before MaxCount draws."""
    rates = defaultdict(float)
    grouped = []

    def combine(chances):
        for item, p in chances.items():
            rates[item] += (1 - rates[item]) * p

    def collect(table):
        for pool in rolls(table, mode):
            row = pool[0]
            ref = int(row[2])
            # Inline guaranteed rolls so shared groups also respect duplicate
            # limits across different references (Ragnaros, Ramparts chest).
            if len(pool) == 1 and ref and float(row[3]) == 100:
                if ref < 1000000 and ref not in AMBIENT:
                    for _ in range(int(row[8])):
                        collect(references[ref])
            elif int(row[6]) and not any(int(r[2]) for r in pool):
                grouped.append(pool)
            else:
                # Alternatives within one roll are mutually exclusive.
                choices = defaultdict(float)
                for r, chance in weights(pool, (), items):
                    ref = int(r[2])
                    if not ref:
                        choices[int(r[1])] += chance
                    elif ref < 1000000 and ref not in AMBIENT:
                        child = drop_rates(references[ref], references, items, mode, int(r[8]))
                        for item, p in child.items():
                            choices[item] += chance * p
                combine(choices)

    for _ in range(repeats):
        collect(entries)
    # Duplicate caps are local to a GroupId and item ID. Keep unrelated
    # pools independent to bound the number of possible outcomes.
    while grouped:
        draws = [grouped.pop(0)]
        group_id = draws[0][0][6]
        ids = {r[1] for r in draws[0]}
        for pool in grouped[:]:
            if pool[0][6] == group_id and any(r[1] in ids for r in pool):
                grouped.remove(pool)
                draws.append(pool)
                ids.update(r[1] for r in pool)
        combine(repeated_rates(draws, items))
    return rates


def rate_token(values, flags):
    def percent(p):
        if p < .0001:
            return '<0.01'
        return f'{100 * p:.2f}'.rstrip('0').rstrip('.')

    if not values or min(values) <= 0 or max(values) > 1.000001:
        raise ValueError(f'Invalid drop probabilities {values}')
    low, high = percent(min(values)), percent(max(values))
    return (low if low == high else f'{low}–{high}') + '%' + flags


def dbc(folder, name):
    data = verified(folder, name)
    count, cols, stride, _ = struct.unpack_from('<4I', data, 4)
    for index in range(count):
        yield struct.unpack_from(f'<{cols}I', data, 20 + index * stride)


# Some older trade-ins are quests, with no vendor cost or currency record.
# Hakkari and Qiraji armor pieces, Qiraji Lord's Insignia and reputation tokens.
QUEST_TOKENS = (set(range(19716, 19725)) | set(range(20926, 20934)) |
                {20884, 20885, 20886, 20888, 20889, 20890, 21229, 21232, 21237,
                 12841, 12843, 29739, 29740, 30809})
# Dedicated turn-ins without quest item flags (librams, Gordok Shackle Key,
# both Bindings of the Windseeker). Ordinary quest materials like linen stay out.
TURN_INS = {11733, 11736, 11737, 18250, 18332, 18333, 18334, 18563, 18564}


def token_ids(folder, items):
    required = {int(x) for r in rows(folder, 'quest_template') for x in r[87:93]}
    missing = (QUEST_TOKENS | TURN_INS) - required
    if missing:
        raise ValueError(f'Expected dedicated quest turn-ins: {sorted(missing)}')
    # Exclude equipment upgrades and crafting reagents that also occur in costs.
    costs = {x for r in dbc(folder, 'ItemExtendedCost.dbc') for x in r[4:9] if x}
    return QUEST_TOKENS | {x for x in costs if x in items
        and int(items[x][12]) == 0 and int(items[x][1]) in (10, 12, 15)}


def label(item):
    cls, subclass, inv = int(item[1]), int(item[2]), int(item[12])
    if cls == 15 and subclass in (2, 5):
        return {2: 'Companion', 5: 'Mount'}[subclass]
    slot = SLOTS[inv]
    kind = (WEAPON.get(subclass) if cls == 2 else ARMOR.get(subclass) if cls == 4 else None)
    if inv in (2, 11, 12, 16, 23):
        return slot
    if slot and kind:
        return f'{slot}, {kind}'
    return slot or kind or TYPES.get(cls, 'Miscellaneous')


# Keep equipment together by armor material or weapon family. Back pieces
# and accessories have their own slots even when flagged as cloth in the DB.
GROUPS = ('Cloth', 'Leather', 'Mail', 'Plate', 'Back', 'Neck',
          'Finger', 'Trinket', 'Shield', 'Held In Off-hand', 'Relic',
          'Weapon', 'Ammo', 'Bag', 'Gem', 'Consumable', 'Miscellaneous',
          'Token', 'Mount', 'Companion', 'Quest Item', 'Recipe', 'Currency', 'Trade Goods')


def sort_key(item, category):
    slot, _, kind = category.partition(', ')
    if int(item[1]) == 2:
        group = 'Weapon'
    elif slot == 'Relic':
        group = slot
    else:
        group = kind or slot
    return (GROUPS.index(group), kind or slot, -int(item[6]), item[4], int(item[0]))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('folder', type=Path)
    parser.add_argument('--lua', default='lua5.1')
    args = parser.parse_args()
    folder = args.folder
    from wrath_loot import (DUNGEON, DUNGEON_CHESTS, DUNGEON_HEROIC_ONLY, DUNGEON_MODES,
                            RAID, RAID_CHESTS, RAID_MASKS, RAID_MODES, HEROIC_RAIDS)

    pins = encounters(args.lua)
    templates = {int(r[0]): (tuple(map(int, r[:4])), int(r[34]))
                 for r in rows(folder, 'creature_template')}
    creature = group(folder, 'creature')
    chest = group(folder, 'gameobject')
    objects = {int(r[0]): (r[3], int(r[9])) for r in rows(folder, 'gameobject_template') if r[1] == '3'}
    references = group(folder, 'reference')
    items = {int(r[0]): r for r in rows(folder, 'item_template')}
    textures = icons(folder)
    tokens = token_ids(folder, items)
    currencies = {r[1] for r in dbc(folder, 'CurrencyTypes.dbc')}
    direct, from_chest, used, drops = set(), {}, {}, {}
    rates = defaultdict(list)
    flags = defaultdict(set)

    def rewards(npc, mode, table, chest_id=None):
        # Dire Maul enables another bit per guard spared. The Shattered
        # Halls executioner's quest drop requires the special loot mode.
        masks = RAID_MASKS.get(npc, (1,))
        if chest_id == 179564:
            masks = (1, 3, 7, 15, 31, 63)
        elif npc == 17301:
            masks = (1, 3)
        chances = [drop_rates(table, references, items, mask) for mask in masks]
        seen = set()
        for drop in expand(table, references):
            item = int(drop[1])
            row = items[item]
            # An emblem can also appear in a vendor's extended cost.
            if item in currencies:
                used[item] = 'Currency'
            elif item in tokens:
                used[item] = 'Token'
            elif (int(drop[4]) or int(row[1]) == 12 or int(row[100]) == 4
                  or int(row[105]) or item in TURN_INS):
                # QuestRequired, quest item class, quest binding or starts a quest.
                used[item] = 'Quest Item'
            elif int(row[6]) in (3, 4, 5):
                used.setdefault(item, label(row))
            else:
                continue
            key = (npc, mode, item)
            if int(drop[4]):
                flags[key].add('q')
            if chest_id:
                flags[key].add('c')
            if item in seen:
                continue
            seen.add(item)
            if len(masks) > 1 and len({p.get(item) for p in chances}) > 1:
                flags[key].add('v')
            rates[key].extend(p[item] for p in chances if p.get(item))
            yield item

    # Classic/BC pins may share NPCs. Native Wrath maps have no pins,
    # so keep one index entry for the whole encounter, including caches.
    npc_modes = {npc: heroic for npcs, heroic in pins.items() for npc in npcs}
    containers = {**CHESTS, **DUNGEON_CHESTS, **RAID_CHESTS}
    overrides = {**DUNGEON_MODES, **RAID_MODES}
    wrath = []
    four_modes = set()

    def collect(npcs, mode):
        key = npcs[0]
        ids, chests = set(), set()
        for npc in npcs:
            variants = templates[npc][0]
            if npc in overrides:
                entries = overrides[npc][mode]
            else:
                entries = (variants[mode] or npc,)
            for entry in entries:
                found = set(rewards(key, mode, creature[templates[entry][1]]))
                direct.update(found)
                ids.update(found)
                if len(npcs) > 1:
                    for item in found:
                        flags[key, mode, item].add('v')
            caches = containers.get(npc, ())
            if mode < len(caches) and caches[mode]:
                value = caches[mode]
                chests.update(value if isinstance(value, tuple) else (value,))

        # Both gunships and all the grand champions share loot templates.
        seen = set()
        for obj in sorted(chests):
            source, loot_id = objects[obj]
            if loot_id in seen:
                continue
            seen.add(loot_id)
            if obj == 179564:
                source = 'Gordok Tribute (guards spared)'
            elif obj in (186648, 186667, 186672, 187021):
                source = 'Timed rescue chest'
            elif obj in (184465, 184849):
                source = 'Cache of the Legion (both keys)'
            for item in rewards(key, mode, chest[loot_id], obj):
                if item in from_chest and from_chest[item] != source:
                    from_chest[item] = 'Encounter chest'
                else:
                    from_chest[item] = source
                ids.add(item)
        return ids

    for npc, heroic_only in sorted(npc_modes.items()):
        by_mode = {}
        if not heroic_only:
            by_mode[0] = collect((npc,), 0)
        if heroic_only or templates[npc][0][1] or len(CHESTS.get(npc, ())) == 2:
            by_mode[1] = collect((npc,), 1)
        if any(by_mode.values()):
            drops[npc] = by_mode

    for instance, bosses in {**DUNGEON, **RAID}.items():
        kind = 'D' if instance in DUNGEON else 'H' if instance in HEROIC_RAIDS else 'R'
        wrath.append(f'    ["{instance}"] = [[{kind}')
        for name, npcs in bosses:
            key = npcs[0]
            if key in drops:
                raise ValueError(f'Duplicate boss key {key}')
            only = key in DUNGEON_HEROIC_ONLY
            wrath.append(f'{name}|{key}' + ('*' if only else ''))
            if kind == 'H':
                four_modes.add(key)
            drops[key] = {}
            for mode in range(int(only), 4 if kind == 'H' else 2):
                drops[key][mode] = collect(npcs, mode)
                if not drops[key][mode]:
                    raise ValueError(f'Missing loot for {name}, mode {mode}')
        wrath.append(']],')

    # Sort after quest and token labels are final. Pre-merge shared pins
    # so all members' equipment comes before any exchange tokens.
    packed_rates = []

    def pack(npcs, key):
        def token(item, mode):
            # Boss alternatives and multi-NPC encounters can share items.
            # Report odds per eligible source, never assume all variants spawn.
            keys = [(npc, mode, item) for npc in npcs if item in drops.get(npc, {}).get(mode, ())]
            marks = set().union(*(flags[k] for k in keys))
            if len(npcs) > 1 and 'c' not in marks:
                marks.add('v')
            return rate_token([p for k in keys for p in rates[k]], ''.join(f for f in 'cvq' if f in marks))

        def ordered(mode):
            ids = {item for npc in npcs for item in drops.get(npc, {}).get(mode, ())}
            ordered_ids = sorted(ids, key=lambda i: sort_key(items[i], used[i]))
            return ' '.join(map(str, ordered_ids)), ' '.join(token(i, mode) for i in ordered_ids)

        ids, chances = zip(*(ordered(i) for i in range(4 if key in four_modes else 2)))
        packed_rates.append(f'    [{key}] = "{"|".join(chances)}",')
        return f'    [{key}] = "{"|".join(ids)}",'

    # Store each item's metadata once. Blocks keep the number of resident
    # strings low and bound each lookup to at most 100 records.
    blocks = defaultdict(list)
    # Append Currency to keep the existing category IDs stable.
    labels = sorted(set(used.values()), key=lambda name: (name == 'Currency', name))
    categories = {name: str(i) for i, name in enumerate(labels, 1)}
    for item in sorted(used):
        row = items[item]
        icon = textures.get(int(row[5]), '')
        chest = from_chest[item] if item not in direct else ''
        # The low bits of FlagsExtra restrict equipment to one faction.
        faction = {1: 'H', 2: 'A'}.get(int(row[8]) & 3, '')
        fields = [row[4], row[6] + faction, categories[used[item]], icon, row[15], row[16], chest]
        if any(c in field for c in ('@', '|', '\n', '\r', ']]') for field in fields):
            raise ValueError(f'Unsupported delimiter in item {item}')
        blocks[item // 100].append(f'@{item}|' + '|'.join(fields))
    output = [
        '-- Generated by tools/addon/build-loot.py from pinned AzerothCore 3.3.5a loot and item data.',
        '-- Dungeons use Normal|Heroic. Raids use 10|25 with |10H|25H where supported.',
        'AzerothRouteLootData = {',
        '  -- Native maps: D dungeon, R raid, H raid with Heroic. * Heroic only.',
        '  wrath = {', *wrath, '  },',
        '  bosses = {',
    ]
    output.extend(pack((npc,), npc) for npc in drops)
    output.extend(['  },', '  groups = {'])
    for npcs in sorted(pins):
        if len(npcs) > 1:
            key = ' '.join(map(str, npcs))
            output.append(pack(npcs, f'"{key}"'))
    output.extend(['  },', '  -- One estimate per sorted item. c = chest, v = variant/source, q = quest.',
                   '  rates = {', *packed_rates])
    output.extend(['  },', '  categories = {', *(f'    "{name}",' for name in categories),
                   '  },', '  -- @ID|name|quality[H/A]|category|icon|item level|minimum level|chest',
                   '  items = {'])
    for block, lines in blocks.items():
        output.extend([f'    [{block}] = [[', *lines, ']],'])
    output.extend(['  },', '}'])
    (ROOT / 'AzerothRoutes/LootData.lua').write_text('\n'.join(output) + '\n', encoding='utf-8')
    print(f'{len(drops)} loot entries, {len(used)} items, {len(from_chest.keys()-direct)} chest-only items')


if __name__ == '__main__':
    main()
