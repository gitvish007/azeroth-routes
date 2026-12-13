# Azeroth Routes

A World of Warcraft 3.3.5a add-on for following the Kalimdor and Eastern Kingdoms dungeon and exploration routes. It detects your character’s continent, reads Wrath achievement credit, and points to the nearest unfinished dungeon or exploration stop on your continent. Kalimdor starts at Orgrimmar. Eastern Kingdoms starts at Silvermoon.

## Install

Download the add-on ZIP under **Assets** on the [latest GitHub release](https://github.com/gvishaal7/wow-dungeon-finder/releases/latest).

Exit WoW and extract the `AzerothRoutes` folder into `Interface/AddOns/`. Check that the manifest is at `Interface/AddOns/AzerothRoutes/AzerothRoutes.toc`. Enable **Azeroth Routes** at character selection. Click the tracker or type `/aroute next` to open your next stop’s zone map. Existing `/kroute` commands and macros also work.

### Upgrading from KalimdorRoute (v3.1 or earlier)

1. With WoW closed, move the old `KalimdorRoute` add-on folder out of `Interface/AddOns/` and install `AzerothRoutes` as described above.
2. To keep manual route overrides and tracker settings, open `WTF/Account/<account>/<realm>/<character>/SavedVariables/` for each character before the first v3.2 login.
3. Copy `KalimdorRoute.lua` to `AzerothRoutes.lua` in that same directory. Keep the original as a backup. If `AzerothRoutes.lua` already exists, keep that file to retain the character’s current settings.

The add-on reads earned dungeon and exploration achievements from WoW on login, even when you start with fresh settings.

## Pick what to track

Open **Interface → AddOns → Azeroth Routes**, or type `/aroute options`. Choose **Dungeons**, **Exploration**, or **Both**. The choice applies to the map pins, progress count, and navigation arrow for this character. Search for a dungeon, exploration stop, or whole exploration zone. Select it and use **Reset / redo**, **Mark done**, or **Use achievement**.

The tracker updates as you move. It compares entrance and exploration coordinates in yards and prefers objectives on your current landmass. For example, in Thunder Bluff with both dungeons unfinished, **Dungeons** points to Wailing Caverns before Ragefire Chasm. The numbers on the map still identify the original route order. Inside a recognized dungeon, the tracker uses its entrance to select the next outdoor destination. The directional arrow resumes outdoors.

## Repeat a dungeon

Type `/aroute redo "Ragefire Chasm"` or select the dungeon in Interface Options. Killing Taragaman the Hungerer on the repeat completes the objective and advances the tracker. First clears use the character’s earned achievement or wing criteria. Repeats use fresh encounter credit seen by the add-on. Use `"Scarlet Monastery"` for all four wings or `"Scarlet Monastery Library"` for just the Library.

| Command | What it does |
| --- | --- |
| `/aroute help` | List commands in chat. |
| `/aroute next` | Open the map at the current target. |
| `/aroute filter dungeons` | Track only dungeons. Use `exploration` or `all` for the other modes. |
| `/aroute redo "Ragefire Chasm"` | Reopen a dungeon, even with an earned achievement. |
| `/aroute done "Ragefire Chasm"` | Mark it complete manually. |
| `/aroute auto "Ragefire Chasm"` | Remove the override and use earned achievement credit. |
| `/aroute redo zone "Durotar"` | Reopen the zone’s exploration stops. The same syntax accepts `done` and `auto`. |

Names work across both continents. You can also right-click a numbered map pin to reopen or finish it, or Shift-right-click to restore achievement tracking. For a revisit to an already discovered area, use **Mark done** after visiting.

## Build and test

Run `python3 tools/package.py` from the repository to create an installable ZIP under `dist/`. Run the Lua 5.1 tests from the repository root.

```sh
for test in tests/test-*.lua; do lua5.1 "$test" || exit 1; done
```

The 643 map stops include two starting landmarks, 611 exploration objectives and 30 dungeon entrance stops. The add-on matches character credit by the numeric achievement and criterion IDs from Wrath build 12340. Expanded map controls, dungeon wing rules, and travel instructions are in [the in-game add-on guide](AzerothRoutes/README.txt).
