# Azeroth Routes

A World of Warcraft 3.3.5a add-on for following the Kalimdor and Eastern Kingdoms dungeon and exploration routes. It detects your character’s continent, reads Wrath achievement credit, and points to the next unfinished objective. Kalimdor starts at Orgrimmar. Eastern Kingdoms starts at Silvermoon.

## Install

Exit WoW and copy the `KalimdorRoute` folder into `Interface/AddOns/`. If upgrading, replace the existing add-on files. The resulting path should be `Interface/AddOns/KalimdorRoute/KalimdorRoute.toc`. Enable **Azeroth Routes** at character selection. In game, type `/kroute next` or click the tracker to open the target’s zone map.

## Repeat a completed dungeon or area

**Right-click a completed numbered pin** to put it back on the route. The tracker displays **Redo** when that stop comes up. **Right-click again** when you finish the repeat. **Shift-right-click** restores automatic achievement tracking. Each character saves its own choices, and reopened stops keep their original route order.

| What you want to do | In-game command |
| --- | --- |
| Repeat Ragefire Chasm | `/kroute kalimdor redo 2` |
| Mark the repeat finished | `/kroute kalimdor done 2` |
| Restore achievement tracking for that stop | `/kroute kalimdor auto 2` |
| Revisit all exploration stops in Durotar | `/kroute kalimdor redo zone Durotar` |
| Restore achievement tracking for Durotar | `/kroute kalimdor auto zone Durotar` |

Zone overrides apply to exploration stops. Dungeon entrances have their own individual overrides. You can omit the continent when acting on your character’s current route. An earned achievement stays on your character. Use **done** or **auto** when you finish a repeat because the game awards that achievement only once.

## Build and test

Run `python3 tools/package.py` from the repository to create an installable ZIP under `dist/`. Run the Lua 5.1 tests from the repository root.

```sh
lua5.1 tests/test-overrides.lua
lua5.1 tests/test-override-controls.lua
lua5.1 tests/test-route.lua
lua5.1 tests/test-pointer.lua
```

The 643 map stops include two starting landmarks, 611 exploration objectives and 30 dungeon entrance stops. The add-on matches character credit by the numeric achievement and criterion IDs from Wrath build 12340. Expanded map controls, dungeon wing rules, and travel instructions are in [the in-game add-on guide](KalimdorRoute/README.txt).
