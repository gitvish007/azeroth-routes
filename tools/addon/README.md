# Addon data, artwork and diagnostics

[All developer tools](../README.md) · [Release tools](../releases/README.md) · [Addon tests](../../tests/addon/)

The addon ships with its maps, textures and encounter data. For a normal build, run `python3 tools/releases/build.py` from the repository root with Python 3.9+ and Lua 5.1. The build uses the files already in [AzerothRoutes/](../../AzerothRoutes/).

Run the commands below from the same root. Replace `/path/to/…` with local input paths. Keep downloaded data outside the repository and use `dist/` for intermediate files.

## Table of contents

| When to use the tool | What to rebuild or check |
| --- | --- |
| You need the source tiles or compiler requirements | [Terrain inputs](#terrain) |
| Classic or Burning Crusade floor masks, map points or shading changed | [Floor textures and placement](#classic-and-burning-crusade-terrain) |
| A Wrath layout, encounter position or native floor order changed | [Wrath terrain and routes](#wrath-terrain) |
| A Classic or Burning Crusade boss moved near stacked corridors | [Boss elevations](#classic-and-burning-crusade-boss-elevations) |
| Stair landings, walking links or path encoding changed | [Floor transitions](#floor-transitions) |
| The scene sheet, trail, entrance or fallback artwork changed | [Scenes and symbols](#scenes-and-symbols) |
| Loot sources, difficulty mappings or probability calculations changed | [Loot catalog and drop rates](#loot-catalog-and-drop-rates) |
| Boss stats, difficulty variants or model references changed | [Boss tooltip portraits](#boss-tooltip-portraits) |
| You changed how the addon loads or releases data | [Checking memory use](#checking-memory-use) |

If the marker drifts or shows the wrong floor after a teleport, start with the [indoor positioning investigation](../../docs/simulations/indoor-position.md). The [simulation handbook](../../docs/simulations/README.md) explains how to replay a case using the shipped data.

## Terrain

Use the [pinned navigation tiles](https://github.com/Elwynsiaa/data/tree/cefe45546e001f7745022479912dd140861a3647/mmaps) for both map generators and the two tracing scripts. The generators verify tile checksums. Compile [render-interiors.cpp](render-interiors.cpp) on a little-endian system with a C++17 compiler.

### Classic and Burning Crusade terrain

[Export the floor meshes](export-interiors.py) with Python 3.9+ and Lua 5.1, then render the full set to update the textures and their matching `FloorArt.lua` together.

```sh
python3 tools/addon/export-interiors.py /path/to/mmaps dist/mesh --lua lua5.1
c++ -O3 -std=c++17 tools/addon/render-interiors.cpp -o dist/render-interiors
dist/render-interiors dist/mesh AzerothRoutes
lua5.1 tests/addon/test-floor-art.lua
```

The exporter verifies each map's source tiles against [geometry-selection.json](data/geometry-selection.json) and extracts the polygons assigned to each floor. A mask stores one bit per polygon in tile order. The exporter includes boss locations, entrances and corridor nodes from the Lua files so that a new projection fits every point.

The renderer shades the original 3D faces in a north-up view. It writes uncompressed 32-bit TGA files with alpha and a matching `FloorArt.lua`. The client places the textures in a 990 × 580 view. The projection compensates for the texture aspect ratio. Built-in lights, permanent objects and locked doors are outside the scope of the walkable geometry.

For a quick preview of a single floor, use `dist/render-interiors dist/mesh dist/sample 389-1`. Always use a separate output directory for a partial render because its placement file will include only the selected floors.

### Wrath terrain

[build-wrath.py](build-wrath.py) creates the additional 24 maps. Use the navigation tiles above and the same revision’s [WorldMapArea.dbc and DungeonMap.dbc](https://github.com/Elwynsiaa/data/tree/cefe45546e001f7745022479912dd140861a3647/dbc), plus [creature_template.sql](https://github.com/azerothcore/azerothcore-wotlk/blob/7c830e60a03ba65eb13b4cf6542f3de476f7d049/data/sql/base/db_world/creature_template.sql). The build uses Python 3.12 with NumPy, SciPy and Pillow. These dependencies run offline and stay out of the ZIP.

```sh
mkdir -p dist/wrath
c++ -O3 -std=c++17 -DCOMPACT_ATLAS tools/addon/render-interiors.cpp -o dist/wrath/render
python3 tools/addon/build-wrath.py /path/to/mmaps /path/to/dbc /path/to/creature_template.sql dist/wrath dist/wrath/render
cp dist/wrath/WrathData.lua AzerothRoutes/
cp dist/wrath/art/Interiors/*.tga AzerothRoutes/Interiors/
lua5.1 tests/addon/test-wrath-paths.lua
lua5.1 tests/addon/test-wrath-events.lua
```

Keep the output directory separate from the addon. The generator embeds the Wrath art projections in `WrathData.lua`. Only the two copy commands above install the results. The renderer samples the same grid at 512 × 256 for these textures.

[Dungeon locations](wrath_dungeons.py) and [raid locations](wrath_raids.py) use north, west and elevation in yards. The first NPC ID for each encounter must match [wrath_loot.py](wrath_loot.py). Update the native client level sequence when reordering plans. The builder matches the pinned tile digest, draws each plan from its assigned polygons and retains both nodes at every plan boundary. It flags disconnected components as gaps or explicit transfers. The Eye of Eternity, the upper Trial arena and the Frozen Throne use approximate open platforms where static tiles omit the scripted floor. See the [simulation report](../../docs/simulations/wrath-interiors.md) for verification.

### Classic and Burning Crusade boss elevations

After changes to the walking graph, encounter anchors or floor selections, use [trace-boss-levels.py](trace-boss-levels.py) to check the generated section of `AzerothRoutes/InteriorData.lua`. Run the command without `--check` to update that section, then repeat the check and the Lua test.

```sh
python3 tools/addon/trace-boss-levels.py /path/to/mmaps --lua lua5.1 --check
lua5.1 tests/addon/test-boss-levels.lua
```

See the [Scholomance replay](../../docs/simulations/scholomance.md) for the elevation confidence rules.

### Floor transitions

After changes to Classic or Burning Crusade navigation geometry, floor masks or graph endpoints, [trace the landings](trace-transitions.py) and rebuild `AzerothRoutes/TransitionData.lua`. The first command replaces `tests/addon/fixtures/transitions.tsv`. To check the existing fixture without writing, run only the second command.

```sh
python3 tools/addon/trace-transitions.py /path/to/mmaps --lua lua5.1
python3 tools/addon/trace-transitions.py /path/to/mmaps --lua lua5.1 --check
lua5.1 tests/addon/support/calibrate.lua --write
lua5.1 tests/addon/test-indoor-transitions.lua --report
```

If only the simplification or encoding changed, start with the Lua commands. Use the [staircase calibration report](../../docs/simulations/staircases.md#rebuild-the-calibration) to check for missing landings and changed routes.

## Scenes and symbols

Use Node.js with `sharp` to repack [atlas-scenes.png](assets/atlas-scenes.png) and the symbols in [pack-scenes.cjs](pack-scenes.cjs). The four backgrounds are decorative and independent of the walkable terrain. The packer draws the trail and entrance from vector shapes.

```sh
node tools/addon/pack-scenes.cjs tools/addon/assets/atlas-scenes.png
lua5.1 tests/addon/test-floor-art.lua
```

The full command writes `SceneEmber.tga`, `SceneKeep.tga`, `SceneGrove.tga`, `SceneArcane.tga`, `Trail.tga`, `Entrance.tga` and `Jergosh.tga` in `AzerothRoutes/`. The map displays one scene per floor with the regular player and boss markers.

### Jergosh tooltip portrait

If only the entrance or [Jergosh portrait](assets/jergosh.png) changed, run `node tools/addon/pack-scenes.cjs` without arguments. This writes just `Entrance.tga` and `Jergosh.tga`. The 128 × 128 portrait covers clients that render the Orc mesh without skin textures. The live portrait takes priority.

### Original art prompt

The built-in image generation tool created both images. See the original prompt for the [scene sheet](assets/prompts/atlas-scenes.txt) or [Jergosh](assets/prompts/jergosh.txt). Repacking the existing PNGs requires no image generation.

## Loot catalog and drop rates

Use the `DIGESTS` list in [build-loot.py](build-loot.py) to identify the seven [SQL dumps](https://github.com/azerothcore/azerothcore-wotlk/tree/7c830e60a03ba65eb13b4cf6542f3de476f7d049/data/sql/base/db_world) and three [client DBC files](https://github.com/Elwynsiaa/data/tree/cefe45546e001f7745022479912dd140861a3647/dbc) required for the catalog. Put all ten files in one directory. The generator verifies the input hashes and replaces `AzerothRoutes/LootData.lua`.

```sh
python3 tools/addon/build-loot.py /path/to/inputs --lua lua5.1
lua5.1 tests/addon/test-loot-data.lua
lua5.1 tests/addon/test-loot-ui.lua
```

Each item ID and its percentage share the same index in the difficulty list. The addon reads only the selected list.

[Wrath sources](wrath_loot.py) pair native map names with encounters in menu order. Each entry uses its first NPC as its storage key, including events with multiple actors. The [creature template](https://www.azerothcore.org/wiki/creature_template) supplies variants. The generator resolves signed references by magnitude, merges chest and creature drops and counts each shared chest loot ID once. See the [pinned scripts](https://github.com/azerothcore/azerothcore-wotlk/tree/7c830e60a03ba65eb13b4cf6542f3de476f7d049/src/server/scripts/Northrend) for encounter masks and cache IDs. The two Trials have distinct entries even though they use the same map art.

Dungeon columns are Normal and Heroic. Raid columns are 10 Normal, 25 Normal, 10 Heroic and 25 Heroic, in that order. Raids without selectable Heroic difficulty omit the last two. Onyxia keeps its atlas entry. The [item flags](https://www.azerothcore.org/wiki/item_template#flagsextra) supply Alliance and Horde labels. Each gear category is stored once. See [loot mode replays](../../docs/simulations/loot-modes.md) for checks.

### Interpreting drop rates

The estimate is the chance of at least one copy from an eligible source at default server rates. The generator applies [AzerothCore loot groups and references](https://www.azerothcore.org/wiki/loot_template) before filtering the visible catalog. It models [duplicate limits](https://github.com/azerothcore/azerothcore-wotlk/blob/7c830e60a03ba65eb13b4cf6542f3de476f7d049/src/server/game/Loot/LootMgr.cpp#L67-L103) on repeat draws. For example, two distinct gear drops from twelve equally likely pieces give each piece a 16.67% chance. Stack size only changes quantity.

| Suffix | Meaning |
| --- | --- |
| `c` | Chest |
| `v` | Encounter variant, special condition or individual source in a shared encounter |
| `q` | Requires quest eligibility |

Ranges show the lowest and highest chances among eligible sources or loot modes. The generator accounts for guards spared in [Dire Maul](https://github.com/azerothcore/azerothcore-wotlk/blob/7c830e60a03ba65eb13b4cf6542f3de476f7d049/src/server/scripts/Kalimdor/DireMaul/instance_dire_maul.cpp) and the [Shattered Halls rescue timer](https://github.com/azerothcore/azerothcore-wotlk/blob/7c830e60a03ba65eb13b4cf6542f3de476f7d049/src/server/scripts/Outland/HellfireCitadel/ShatteredHalls/instance_shattered_halls.cpp). These values exclude the chance of spawning a variant, unlocking a chest or winning a group roll. Realm settings, scripts and eligibility rules can change actual drops.

## Boss tooltip portraits

Use `creature_template.sql` and `creature_classlevelstats.sql` from the [pinned world database](https://github.com/azerothcore/azerothcore-wotlk/tree/7c830e60a03ba65eb13b4cf6542f3de476f7d049/data/sql/base/db_world). [build-boss-stats.py](build-boss-stats.py) combines these with the [portrait references](data/boss-portraits.txt) to write `AzerothRoutes/BossStats.lua`. Append `--check` to the Python command to verify the current data without writing.

```sh
python3 tools/addon/build-boss-stats.py /path/to/data/sql/base/db_world --lua lua5.1
lua5.1 tests/addon/test-boss-stats.lua
lua5.1 tests/addon/test-boss-info.lua
```

The addon reads stats on hover for the current instance difficulty and raid size. Live health and mana take priority over generated estimates. Changing loot filters leaves the tooltip on the active difficulty.

Each reference row lists the lowercase model filename without its extension, the fallback icon name and one or more base NPC IDs. Difficulty variants share the base portrait. To check a model, follow the NPC’s first [creature_template_model](https://github.com/azerothcore/azerothcore-wotlk/blob/7c830e60a03ba65eb13b4cf6542f3de476f7d049/data/sql/base/db_world/creature_template_model.sql) display ID through `CreatureDisplayInfo` to `CreatureModelData`. The client [DBC files](https://github.com/Elwynsiaa/data/tree/cefe45546e001f7745022479912dd140861a3647/dbc) include `SpellIcon` for checking icon names. Prefer a matching boss achievement icon where available. Other entries use a representative creature or ability icon. The addon references these by name and loads the art from the client.

## Checking memory use

From the repository root, run `lua5.1 tools/addon/measure-memory.lua`. To compare another build under identical simulated conditions, pass its extracted `AzerothRoutes` directory as the argument. The script loads the manifest, browses Kalimdor and Blackfathom Deeps, and repeats visits to Ragefire Chasm and Karazhan with loot open and closed.

The readings show Lua memory retained after garbage collection and a count of simulated UI objects. The client also manages native frames and textures. Use in-game tests to check those costs and peak usage. Only the benchmark and tests force collection.
