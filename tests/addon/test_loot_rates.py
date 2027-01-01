"""Exercise the offline loot estimator without the full database dumps."""
from pathlib import Path
import runpy
import unittest

generator = runpy.run_path(str(Path(__file__).resolve().parents[2] / 'tools' / 'addon' / 'build-loot.py'))
drop_rates = generator['drop_rates']
rate_token = generator['rate_token']


def row(item, chance, group=0, reference=0, count=1, mode=1):
    # Mirror a parsed *_loot_template row, including the string field types.
    return list(map(str, (0, item, reference, chance, 0, mode, group, 1, count, '')))


# InventoryType at index 12 controls duplicate caps.
GEAR = {i: ['0'] * 12 + ['1'] for i in range(1, 7)}
TOKENS = {i: ['0'] * 13 for i in range(1, 4)}


class LootRatesTest(unittest.TestCase):
    def test_independent_rolls_and_stack_size(self):
        rates = drop_rates([row(1, 20, count=5), row(1, 50, 1), row(2, .5)], {}, GEAR)
        self.assertAlmostEqual(rates[1], .6)
        self.assertAlmostEqual(rates[2], .005)

    def test_group_includes_hidden_competitors_and_obeys_loot_mode(self):
        rows = [row(1, 10, 1), row(2, 0, 1), row(3, 0, 1), row(4, 30, 1, mode=2)]
        self.assertEqual(drop_rates(rows, {}, GEAR), {1: .1, 2: .45, 3: .45})
        self.assertAlmostEqual(drop_rates(rows, {}, GEAR, mode=3)[2], .3)

    def test_conditional_nested_reference_rolls_gate_once(self):
        refs = {10: [row(0, 50, reference=20, count=2)],
                20: [row(i, 0, 1) for i in range(1, 4)]}
        table = [row(0, 30, 1, reference=10), row(4, 0, 1)]
        rates = drop_rates(table, refs, GEAR)
        self.assertAlmostEqual(rates[1], .3 * .5 * 2 / 3)
        self.assertAlmostEqual(rates[4], .7)

    def test_multiple_rolls_can_repeat_tokens_but_not_gear(self):
        refs = {10: [row(i, 0, 1) for i in range(1, 4)]}
        table = [row(0, 100, reference=10, count=2)]
        self.assertAlmostEqual(drop_rates(table, refs, GEAR)[1], 2 / 3)
        self.assertAlmostEqual(drop_rates(table, refs, TOKENS)[1], 1 - (2 / 3) ** 2)

    def test_mixed_groups_after_first_gear_roll(self):
        pool = [row(1, 20, 1), row(2, 0, 1), row(3, 0, 1)]
        rates = drop_rates(pool, {}, GEAR, repeats=2)
        self.assertAlmostEqual(rates[1], .2 + .8 * .2)
        self.assertAlmostEqual(rates[2], .4 + .2 * .5 + .4 * .8)
        self.assertAlmostEqual(sum(rates.values()), 2)

    def test_overlapping_gear_groups_across_references(self):
        refs = {10: [row(1, 0, 1), row(2, 0, 1)], 20: [row(2, 0, 1), row(3, 0, 1)]}
        table = [row(0, 100, reference=10), row(0, 100, reference=20)]
        self.assertEqual(drop_rates(table, refs, GEAR), {1: .5, 2: .75, 3: .75})

    def test_packed_precision_and_ranges(self):
        self.assertEqual(rate_token([.00001], 'q'), '<0.01%q')
        self.assertEqual(rate_token([1 / 6], ''), '16.67%')
        self.assertEqual(rate_token([.25, .1, .15], 'cv'), '10–25%cv')
        self.assertEqual(rate_token([1], ''), '100%')
        for invalid in ([], [0], [1.1]):
            with self.assertRaises(ValueError):
                rate_token(invalid, '')
