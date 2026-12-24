# Building the interior artwork

All game textures are already packaged in `AzerothRoutes/`. Players can install the ZIP without these tools. Run these commands from the repository root to regenerate the artwork.

## Terrain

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

## Scenes and symbols

The four illustrations in [atlas-scenes.png](atlas-scenes.png) are decorative backgrounds. Their edges are independent of the walkable surface. The built-in image generation tool created the original sheet. The compass and trail use vector shapes defined in `pack-scenes.cjs`. To pack these assets, use Node.js with the `sharp` module available.

```sh
node tools/pack-scenes.cjs tools/atlas-scenes.png
```

This writes `SceneEmber.tga`, `SceneKeep.tga`, `SceneGrove.tga`, `SceneArcane.tga`, `Compass.tga` and `Trail.tga` in `AzerothRoutes/`. Only the scene for the current floor is assigned to the displayed map. The game uses the regular boss and player markers.

### Original art prompt

```text
Create ONE seamless game UI texture atlas, 2048 by 1152 pixels, landscape 16:9, exactly a 2 by 2 grid with FOUR equal edge-to-edge rectangular panels. Each quadrant is a different wide 16:9 scenic background for a dark fantasy RPG dungeon atlas. All four touch at the exact center, without gutters, no frames, no dividers. No text, no symbols, no characters, no logos, no numbers, no UI elements, no actual map paths. All original painted art. The middle 60% of EACH panel is deep shadowy near-black smoky fog, calm and uncluttered, fading into masterfully illustrated surroundings at the far left and far right margins. Delicate atmospheric detail with brush-painted, angular silhouettes like finely illustrated early fantasy MMO loading screen art. Distinct depth of field, subtle color, sharp ornate detailing around the edges. The point of interest in each scene stays at the left and right edges, never in the center as a floorplan will overlay it.
TOP LEFT quarter: magma cavern, dark basalt spires and chains, a fierce spiked iron brazier on far left lit by flame, a narrow orange lava fall on far right, glowing ember particles against dark smoke. Rich burnt umber and orange.
TOP RIGHT: midnight blue gothic castle dungeon, looming stone masonry arches, tattered dark red banners, wrought-iron gate and little pools of candlelight on either side, torch sconces, dark misty blue middle.
BOTTOM LEFT: jade and moss green flooded grotto, ancient carved ruins and tangled roots overhanging at the edges, tiny turquoise luminous fungi, light rays through leaves reaching a dark still pool, lost in central mist.
BOTTOM RIGHT: enchanted purple astral citadel. Exquisitely engraved tall elven stone pillars and small luminous violet crystals anchored on the left and right ledges, starry motes in a dark indigo void in the center. Preserve the 2x2 layout with no margins and equal panels.
```
