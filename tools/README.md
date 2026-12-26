# Building the interior artwork

All game textures are already packaged in `AzerothRoutes/`. Players can install the ZIP without these tools. Run these commands from the repository root to regenerate the artwork.

For route calibration, see [staircases and floor transitions](../docs/simulations/staircases.md). The [simulation handbook](../docs/simulations/README.md) lists other offline checks and the process for recording a new case.

## Classic and Burning Crusade terrain

Use Python 3.9 or later, Lua 5.1, a C++17 compiler on a little-endian system and the [navigation tiles used for the map data](https://github.com/Elwynsiaa/data/tree/cefe45546e001f7745022479912dd140861a3647/mmaps).

```sh
python3 tools/export-interiors.py /path/to/mmaps dist/mesh --lua lua5.1
c++ -O3 -std=c++17 tools/render-interiors.cpp -o dist/render-interiors
dist/render-interiors dist/mesh AzerothRoutes
lua5.1 tests/test-floor-art.lua
```

The exporter verifies each map's source tiles against `geometry-selection.json` and extracts the polygons assigned to each floor. A mask stores one bit per polygon in tile order. The exporter includes boss locations, entrances and corridor nodes from the Lua files so that a new projection fits every point.

The renderer shades the original 3D faces in a north-up view. It writes uncompressed 32-bit TGA files with alpha and a matching `FloorArt.lua`. The client places the textures in a 990 × 580 view. The projection compensates for the texture aspect ratio. Built-in lights, permanent objects and locked doors are outside the scope of the walkable geometry.

For a quick preview of a single floor, use `dist/render-interiors dist/mesh dist/sample 389-1`. Always use a separate output directory for a partial render because its placement file will include only the selected floors.

## Wrath terrain

[build-wrath.py](build-wrath.py) creates the additional 24 maps. Use the navigation tiles above and the same revision’s [WorldMapArea.dbc and DungeonMap.dbc](https://github.com/Elwynsiaa/data/tree/cefe45546e001f7745022479912dd140861a3647/dbc), plus [creature_template.sql](https://github.com/azerothcore/azerothcore-wotlk/blob/7c830e60a03ba65eb13b4cf6542f3de476f7d049/data/sql/base/db_world/creature_template.sql). The build uses Python 3.12 with NumPy, SciPy and Pillow. These dependencies run offline and stay out of the ZIP.

```sh
mkdir -p dist/wrath
c++ -O3 -std=c++17 -DCOMPACT_ATLAS tools/render-interiors.cpp -o dist/wrath/render
python3 tools/build-wrath.py /path/to/mmaps /path/to/dbc /path/to/creature_template.sql dist/wrath dist/wrath/render
cp dist/wrath/WrathData.lua AzerothRoutes/
cp dist/wrath/art/Interiors/*.tga AzerothRoutes/Interiors/
lua5.1 tests/test-wrath-paths.lua
lua5.1 tests/test-wrath-events.lua
```

Keep the output directory separate from the addon. The generator embeds the Wrath art projections in `WrathData.lua`. Only the two copy commands above install the results. The renderer samples the same grid at 512 × 256 for these textures.

[Dungeon locations](wrath_dungeons.py) and [raid locations](wrath_raids.py) use north, west and elevation in yards. The first encounter ID must match [wrath_loot.py](wrath_loot.py). Update the native client level sequence when reordering plans. The builder matches the pinned tile digest, draws each plan from its assigned polygons and retains both nodes at every plan boundary. It flags disconnected components as gaps or explicit transfers. The Eye of Eternity, the upper Trial arena and the Frozen Throne use approximate open platforms where static tiles omit the scripted floor. See the [simulation report](../docs/simulations/wrath-interiors.md) for verification.

## Classic and Burning Crusade boss elevations

After changing the walking graph, encounter anchors or floor selections, run `python3 tools/trace-boss-levels.py /path/to/mmaps --lua lua5.1` with the pinned terrain tiles. Add `--check` to verify the generated section of `InteriorData.lua` without writing. See the [Scholomance replay](../docs/simulations/scholomance.md) for the confidence rules and tests.

## Checking memory use

From the repository root, run `lua5.1 tools/measure-memory.lua`. To compare another build under identical simulated conditions, pass its extracted `AzerothRoutes` directory as the argument. The script loads the manifest, browses Kalimdor and Blackfathom Deeps, and repeats visits to Ragefire Chasm and Karazhan with loot open and closed.

The readings show Lua memory retained after garbage collection and a count of simulated UI objects. The client also manages native frames and textures. Use in-game tests to check those costs and peak usage. Only the benchmark and tests force collection.

## Scenes and symbols

The four illustrations in [atlas-scenes.png](atlas-scenes.png) are decorative backgrounds. Their edges are independent of the walkable surface. The built-in image generation tool created the original sheet. The trail and entrance portal use vector shapes defined in `pack-scenes.cjs`. To pack these assets, use Node.js with the `sharp` module available.

```sh
node tools/pack-scenes.cjs tools/atlas-scenes.png
```

This writes `SceneEmber.tga`, `SceneKeep.tga`, `SceneGrove.tga`, `SceneArcane.tga`, `Trail.tga`, `Entrance.tga` and `Jergosh.tga` in `AzerothRoutes/`. Only the scene for the current floor is assigned to the displayed map. The game uses the regular boss and player markers.

### Original art prompt

```text
Create ONE seamless game UI texture atlas, 2048 by 1152 pixels, landscape 16:9, exactly a 2 by 2 grid with FOUR equal edge-to-edge rectangular panels. Each quadrant is a different wide 16:9 scenic background for a dark fantasy RPG dungeon atlas. All four touch at the exact center, without gutters, no frames, no dividers. No text, no symbols, no characters, no logos, no numbers, no UI elements, no actual map paths. All original painted art. The middle 60% of EACH panel is deep shadowy near-black smoky fog, calm and uncluttered, fading into masterfully illustrated surroundings at the far left and far right margins. Delicate atmospheric detail with brush-painted, angular silhouettes like finely illustrated early fantasy MMO loading screen art. Distinct depth of field, subtle color, sharp ornate detailing around the edges. The point of interest in each scene stays at the left and right edges, never in the center as a floorplan will overlay it.
TOP LEFT quarter: magma cavern, dark basalt spires and chains, a fierce spiked iron brazier on far left lit by flame, a narrow orange lava fall on far right, glowing ember particles against dark smoke. Rich burnt umber and orange.
TOP RIGHT: midnight blue gothic castle dungeon, looming stone masonry arches, tattered dark red banners, wrought-iron gate and little pools of candlelight on either side, torch sconces, dark misty blue middle.
BOTTOM LEFT: jade and moss green flooded grotto, ancient carved ruins and tangled roots overhanging at the edges, tiny turquoise luminous fungi, light rays through leaves reaching a dark still pool, lost in central mist.
BOTTOM RIGHT: enchanted purple astral citadel. Exquisitely engraved tall elven stone pillars and small luminous violet crystals anchored on the left and right ledges, starry motes in a dark indigo void in the center. Preserve the 2x2 layout with no margins and equal panels.
```

### Loot catalog and drop rates

Run `python3 tools/build-loot.py /path/to/inputs --lua lua5.1` with the seven SQL dumps and three DBC files listed in `DIGESTS` in one directory. The generator checks the pinned input hashes and writes `AzerothRoutes/LootData.lua`. Every packed item ID has a matching percentage at the same position in the boss or group’s difficulty list. The add-on reads only the selected list.

[Wrath sources](wrath_loot.py) pair native map names with encounters in menu order. Each entry uses its first NPC as its storage key, including events with multiple actors. The [creature template](https://www.azerothcore.org/wiki/creature_template) supplies variants. The generator resolves signed references by magnitude, merges chest and creature drops and counts each shared chest loot ID once. See the [pinned scripts](https://github.com/azerothcore/azerothcore-wotlk/tree/7c830e60a03ba65eb13b4cf6542f3de476f7d049/src/server/scripts/Northrend) for encounter masks and cache IDs. The two Trials have distinct entries even though they use the same map art.

The packed columns are Normal and Heroic for dungeons, or 10 Normal, 25 Normal, 10 Heroic and 25 Heroic for raids. Raids without selectable Heroic difficulty omit the last two. Onyxia keeps its atlas entry. The [item flags](https://www.azerothcore.org/wiki/item_template#flagsextra) supply Alliance and Horde labels. Each gear category is stored once. See [loot mode replays](../docs/simulations/loot-modes.md) for checks.

The estimate is the chance of at least one copy from an eligible source at default server rates. The generator applies [AzerothCore loot groups and references](https://www.azerothcore.org/wiki/loot_template) before filtering the visible catalog. It models [duplicate limits](https://github.com/azerothcore/azerothcore-wotlk/blob/7c830e60a03ba65eb13b4cf6542f3de476f7d049/src/server/game/Loot/LootMgr.cpp#L67-L103) on repeat draws. For example, two distinct gear drops from twelve equally likely pieces give each piece a 16.67% chance. Stack size only changes quantity.

Suffix `c` indicates a chest, `v` indicates an encounter variant, special condition or individual source in a shared encounter, and `q` means the loot row requires quest eligibility. Ranges show the lowest and highest chances among eligible sources or loot modes. The generator accounts for guards spared in [Dire Maul](https://github.com/azerothcore/azerothcore-wotlk/blob/7c830e60a03ba65eb13b4cf6542f3de476f7d049/src/server/scripts/Kalimdor/DireMaul/instance_dire_maul.cpp) and the [Shattered Halls rescue timer](https://github.com/azerothcore/azerothcore-wotlk/blob/7c830e60a03ba65eb13b4cf6542f3de476f7d049/src/server/scripts/Outland/HellfireCitadel/ShatteredHalls/instance_shattered_halls.cpp). These values exclude the chance of spawning a variant, unlocking a chest or winning a group roll. Realm settings, scripts and eligibility rules can change actual drops.

### Boss tooltip portraits

Run `python3 tools/build-boss-stats.py /path/to/data/sql/base/db_world --lua lua5.1` with the pinned SQL dumps listed in the script. It combines combat stats and [portrait references](boss-portraits.txt) into blocks that the addon reads on hover. The tooltip selects the NPC variant for the current instance difficulty and raid size. Live health and mana take priority over generated estimates. Changing loot filters leaves the tooltip on the active difficulty.

Each reference row lists the lowercase model filename without its extension, the fallback icon name and one or more base NPC IDs. Difficulty variants share the base portrait. To check a model, follow the NPC’s first [creature_template_model](https://github.com/azerothcore/azerothcore-wotlk/blob/7c830e60a03ba65eb13b4cf6542f3de476f7d049/data/sql/base/db_world/creature_template_model.sql) display ID through `CreatureDisplayInfo` to `CreatureModelData`. The client [DBC files](https://github.com/Elwynsiaa/data/tree/cefe45546e001f7745022479912dd140861a3647/dbc) include `SpellIcon` for checking icon names. Prefer a matching boss achievement icon where available. Other entries use a representative creature or ability icon. The addon references these by name and loads the art from the client.

### Jergosh tooltip portrait

The built-in image generation tool created [jergosh.png](jergosh.png), an illustration for clients that render the Orc mesh without skin textures. The live portrait takes priority. Run `node tools/pack-scenes.cjs` without arguments to rebuild just the portal and the fallback portrait. The addon ships a 128 × 128 TGA.

```text
Static square tiny icon illustration for an orc warlock boss tooltip in a fantasy dungeon guide. Original painted dark green orc warlock portrait with short black hair, heavy dark eyebrows, angular brow, broad pronounced lower jaw, two upturned ivory tusks, pointed ears, fiery amber eyes and a dark red-purple high collar with a subtle gold edge. Facing near front turned just a little to the right, intense stern look. Frame the face tightly to fill 90 percent of square, like a fantasy character select portrait, angled amber side-light from volcanic cave and subtle cool teal rim light. Almost-black, subtly warm dark background. Chunky stylized realistic 3D painted game-art shading. Prioritize legibility as a very small 36 pixel portrait. No border, text, symbols, weapons, headpiece, overlays or branding. No UI, no other figures.
```
