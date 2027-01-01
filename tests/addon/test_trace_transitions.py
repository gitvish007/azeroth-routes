"""Exercise Detour floor crossings without installing the navigation tiles."""
from pathlib import Path
import runpy
import struct
import unittest


generator = runpy.run_path(str(Path(__file__).resolve().parents[2] / 'tools' / 'addon' / 'trace-transitions.py'))
landing = generator['landing']
mesh = generator['mesh']
walk = generator['walk']


def tile(*squares):
    """Build Detour squares with links on their eastern and western edges."""
    header = bytearray(120)
    struct.pack_into('<II', header, 44, len(squares), 4 * len(squares))
    vertices = bytearray()
    polygons = bytearray()
    for i, (w, n, height, east, west, flags) in enumerate(squares):
        for dw, dn in ((0, 0), (1, 0), (1, 1), (0, 1)):
            vertices.extend(struct.pack('<fff', w + dw, height, n + dn))
        polygons.extend(struct.pack('<4x6H6HHBx', *range(i*4, i*4+4), 0, 0,
                                    0, east, 0, west, 0, 0, flags, 4))
    return header + vertices + polygons


class TransitionTest(unittest.TestCase):
    def test_exporter_writes_the_fixture_used_by_the_lua_replay(self):
        fixture = Path(__file__).resolve().parent / 'fixtures' / 'transitions.tsv'
        self.assertEqual(generator['FIXTURE'], fixture)
        with fixture.open() as rows:
            self.assertEqual(rows.readline(), generator['HEADER'])

    def test_boss_level_generator_can_find_its_section(self):
        path = generator['TOOLS'] / 'trace-boss-levels.py'
        levels = runpy.run_path(str(path))
        self.assertEqual(levels['ATLAS'], Path(__file__).resolve().parents[2] / 'AzerothRoutes/InteriorData.lua')
        before, after = levels['ATLAS'].read_text().split(levels['BEGIN'])
        self.assertNotIn(levels['END'], before)
        self.assertEqual(after.count(levels['END']), 1)

    def test_floor_mask_disambiguates_stacked_landings(self):
        centers = [(11, 22, 5), (11, 22, 15)]
        self.assertEqual(landing(centers, b'\x02', 11, 22), 1)
        with self.assertRaisesRegex(ValueError, 'No matching floor polygon'):
            landing(centers, b'\x01', 12, 22)

    def test_walk_across_tile_boundary_and_internal_link(self):
        centers, graph = mesh([
            tile((0, 3, 5, 0x8000, 0, 1)),
            tile((1, 3, 5, 2, 0x8004, 1), (2, 3, 6, 0, 1, 1)),
        ])
        self.assertEqual(centers[-1], (2.5, 3.5, 6))
        self.assertEqual(walk(graph, 0, 2), [0, 1, 2])
        self.assertEqual(walk(graph, 2, 0), [2, 1, 0])

    def test_disjoint_and_stacked_portals_do_not_connect(self):
        _, graph = mesh([
            tile((0, 0, 0, 0x8000, 0, 1)),
            tile((1, 1, 0, 0, 0x8004, 1), (1, 0, 10, 0, 0x8004, 1)),
        ])
        for target in (1, 2):
            with self.assertRaisesRegex(ValueError, 'Disconnected'):
                walk(graph, 0, target)

    def test_blocked_polygon_cannot_be_used_as_a_shortcut(self):
        _, graph = mesh([tile((0, 0, 0, 2, 0, 1), (1, 0, 0, 3, 1, 4), (2, 0, 0, 0, 2, 1))])
        with self.assertRaisesRegex(ValueError, 'Disconnected'):
            walk(graph, 0, 2)

    def test_equal_cost_paths_use_stable_polygon_order(self):
        graph = [[(2, 1), (1, 1), (3, 4)], [(3, 1)], [(3, 1)], []]
        self.assertEqual(walk(graph, 0, 3), [0, 1, 3])
        graph[0].reverse()
        self.assertEqual(walk(graph, 0, 3), [0, 1, 3])
