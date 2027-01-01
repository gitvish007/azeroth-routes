# Taragaman’s east bridge

The snapshot.25 screenshot shows the tracker pointing straight at Taragaman from 22 yards away while the map sends the player back around the lava. The tracker reports horizontal range on this floor. The dots follow the walking graph.

The [route replay](../../tests/addon/test-indoor-routing.lua) starts 21 yards east and seven yards south of Taragaman, approximating the screenshot. Run it from the repository root with Lua 5.1.

```sh
lua5.1 tests/addon/test-indoor-routing.lua
lua5.1 tests/addon/test-indoor-ledges.lua
lua5.1 tests/addon/test-boss-levels.lua
```

The original route started with a gap and drew about 205 yards of dots via the south bridge. The [Ragefire graph](../../AzerothRoutes/IndoorPaths.lua) now connects the east bridge junction (124) to the boss platform (295). The 33.5-yard span follows connected terrain above the lava. The replay draws 22.6 yards from the same position, including the short step to the bridge centerline.

The test also approaches from the east bank in two-yard steps, checks that the distance keeps decreasing and turns back toward the entrance from mid-bridge. The existing wall and ledge cases still reject shortcuts through blocked ground or between levels. In game, check the direction of the dots when opening the map on the east bridge with Taragaman in front.
