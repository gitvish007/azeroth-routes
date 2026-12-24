"""Generate the lazy boss item index for WoW 3.3.5a.

Use Python 3 and Lua 5.1 with the pinned data in a local directory.
    python3 tools/build-loot.py /path/to/inputs --lua lua5.1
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
import json
from pathlib import Path
import struct
import subprocess


ROOT = Path(__file__).resolve().parents[1]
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
            out[display] = 'Interface\\Icons\\' + name
    return out


def encounters(lua):
    query = """
        dofile("AzerothRoutes/InteriorData.lua")
        for _, map in pairs(AzerothRouteInteriors) do
            for _, floor in ipairs(map.floors) do
                for _, boss in ipairs(floor.bosses) do
                    for _, npc in ipairs(boss[5]) do print(npc, boss.heroic and 1 or 0) end
                end
            end
        end
    """
    data = subprocess.check_output([lua, '-'], input=query, text=True, cwd=ROOT)
    return {int(n): mode == '1' for n, mode in (s.split() for s in data.splitlines())}


def group(folder, source):
    grouped = defaultdict(list)
    for row in rows(folder, source + '_loot_template'):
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
    # Include currencies and non-equippable vendor tokens, excluding equipment
    # upgrades and crafting reagents that also occur in extended costs.
    currency = {r[1] for r in dbc(folder, 'CurrencyTypes.dbc')}
    costs = {x for r in dbc(folder, 'ItemExtendedCost.dbc') for x in r[4:9] if x}
    return QUEST_TOKENS | currency | {x for x in costs if x in items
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


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('folder', type=Path)
    parser.add_argument('--lua', default='lua5.1')
    args = parser.parse_args()
    folder = args.folder
    pins = encounters(args.lua)
    templates = {int(r[0]): (int(r[1]), int(r[34])) for r in rows(folder, 'creature_template')}
    creature = group(folder, 'creature')
    chest = group(folder, 'gameobject')
    objects = {int(r[0]): (r[3], int(r[9])) for r in rows(folder, 'gameobject_template') if r[1] == '3'}
    references = group(folder, 'reference')
    items = {int(r[0]): r for r in rows(folder, 'item_template')}
    textures = icons(folder)
    tokens = token_ids(folder, items)
    direct, from_chest, used, available = set(), {}, {}, set()

    def rewards(table):
        for drop in expand(table, references):
            item = int(drop[1])
            row = items[item]
            if item in tokens:
                used[item] = 'Token'
            elif (int(drop[4]) or int(row[1]) == 12 or int(row[100]) == 4
                  or int(row[105]) or item in TURN_INS):
                # QuestRequired, quest item class, quest binding or starts a quest.
                used[item] = 'Quest Item'
            elif int(row[6]) in (3, 4):
                used.setdefault(item, label(row))
            else:
                continue
            yield item

    lines = ['catalog = {', '  bosses = {']
    for npc, heroic_only in sorted(pins.items()):
        variant = templates[npc][0]
        containers = CHESTS.get(npc, ())
        modes = []
        if not heroic_only:
            modes.append(('normal', npc, 0))
        if heroic_only or variant or len(containers) == 2:
            modes.append(('heroic', variant or npc, 1))
        fields = []
        for mode, entry, index in modes:
            table = creature[templates[entry][1]]
            ids = set(rewards(table))
            direct.update(ids)
            if containers:
                obj = containers[index]
                source, loot_id = objects[obj]
                if obj == 179564:
                    source = 'Gordok Tribute (guards spared)'
                elif obj in (186648, 186667, 186672, 187021):
                    source = 'Timed rescue chest'
                elif obj in (184465, 184849):
                    source = 'Cache of the Legion (both keys)'
                for item in rewards(chest[loot_id]):
                    from_chest[item] = source
                    ids.add(item)
            if ids:
                available.add(npc)
            ordered = sorted(ids, key=lambda a: (-int(items[a][6]), items[a][4], a))
            fields.append(mode + ' = {' + ', '.join(map(str, ordered)) + '}')
        lines.append('    [%d] = {%s},' % (npc, ', '.join(fields)))
    lines.extend(['  },', '  -- Name, quality, slot/type, client icon path, item level, minimum level, optional chest.',
                  '  items = {'])
    for item in sorted(used):
        row = items[item]
        values = [row[4], int(row[6]), used[item], textures.get(int(row[5])), int(row[15]), int(row[16])]
        if item not in direct and item in from_chest:
            values.append(from_chest[item])
        fields = ', '.join(json.dumps(v, ensure_ascii=False) if v is not None else 'nil' for v in values)
        lines.append('    [%d] = {%s},' % (item, fields))
    lines.extend(['  },', '}'])
    output = [
        '-- Generated by tools/build-loot.py from pinned AzerothCore 3.3.5a loot and item data.',
        '-- Only the availability index is built on login. Onyxia uses 10 and 25 players.',
        'AzerothRouteLootAvailable = {',
    ]
    flags = [f'[{npc}] = true,' for npc in sorted(available)]
    output.extend('    ' + ' '.join(flags[i:i + 6]) for i in range(0, len(flags), 6))
    output.extend(['}', '', 'local catalog', 'function AzerothRouteLoadLootData()',
                   '    if catalog then return catalog end'])
    output.extend('    ' + line for line in lines)
    output.extend(['    return catalog', 'end'])
    (ROOT / 'AzerothRoutes/LootData.lua').write_text('\n'.join(output) + '\n', encoding='utf-8')
    print(f'{len(available)}/{len(pins)} NPCs, {len(used)} items, {len(from_chest.keys()-direct)} chest-only items')


if __name__ == '__main__':
    main()
