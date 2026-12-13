# Azeroth Routes

A World of Warcraft 3.3.5a add-on for following the Kalimdor and Eastern Kingdoms dungeon and exploration routes. It detects your character’s continent, reads Wrath achievement credit, and points to the next unfinished objective. Kalimdor starts at Orgrimmar. Eastern Kingdoms starts at Silvermoon.

## Install

Download the add-on ZIP under **Assets** on the [latest GitHub release](https://github.com/gvishaal7/wow-dungeon-finder/releases/latest).

Exit WoW and extract the `AzerothRoutes` folder into `Interface/AddOns/`. Check that the manifest is at `Interface/AddOns/AzerothRoutes/AzerothRoutes.toc`. Enable **Azeroth Routes** at character selection. Click the tracker or type `/aroute next` to open your next stop’s zone map. Existing `/kroute` commands and macros also work.

### Upgrading from KalimdorRoute (v3.1 or earlier)

1. With WoW closed, move the old `KalimdorRoute` add-on folder out of `Interface/AddOns/` and install `AzerothRoutes` as described above.
2. To keep manual route overrides and tracker settings, open `WTF/Account/<account>/<realm>/<character>/SavedVariables/` for each character before the first v3.2 login.
3. Copy `KalimdorRoute.lua` to `AzerothRoutes.lua` in that same directory. Keep the original as a backup. If `AzerothRoutes.lua` already exists, keep that file to retain the character’s current settings.

The add-on reads earned dungeon and exploration achievements from WoW on login, even when you start with fresh settings.

## Repeat a completed dungeon or area

**Right-click a completed numbered pin** to put it back on the route. The tracker displays **Redo** when that stop comes up. **Right-click again** when you finish the repeat. **Shift-right-click** restores automatic achievement tracking. Each character saves its own choices, and reopened stops keep their original route order.

| What you want to do | In-game command |
| --- | --- |
| Repeat Ragefire Chasm | `/aroute kalimdor redo 2` |
| Mark the repeat finished | `/aroute kalimdor done 2` |
| Restore achievement tracking for that stop | `/aroute kalimdor auto 2` |
| Revisit all exploration stops in Durotar | `/aroute kalimdor redo zone Durotar` |
| Restore achievement tracking for Durotar | `/aroute kalimdor auto zone Durotar` |

Zone overrides apply to exploration stops. Dungeon entrances have their own individual overrides. You can omit the continent when acting on your character’s current route. An earned achievement stays on your character. Use **done** or **auto** when you finish a repeat because the game awards that achievement only once.

## Build and test

Run `python3 tools/package.py` from the repository to create an installable ZIP under `dist/`. Run the Lua 5.1 tests from the repository root.

```sh
lua5.1 tests/test-overrides.lua
lua5.1 tests/test-override-controls.lua
lua5.1 tests/test-route.lua
lua5.1 tests/test-pointer.lua
```

The 643 map stops include two starting landmarks, 611 exploration objectives and 30 dungeon entrance stops. The add-on matches character credit by the numeric achievement and criterion IDs from Wrath build 12340. Expanded map controls, dungeon wing rules, and travel instructions are in [the in-game add-on guide](AzerothRoutes/README.txt).
