"""#66. Run directly from the repository root with Python and Lune."""
import csv
import subprocess
import tempfile
import unittest
from pathlib import Path


class Pace(unittest.TestCase):
    def test_censored(self):
        from pace_report import quantile
        self.assertEqual(quantile([10, 1, None, 2], .5), 2)
        self.assertIsNone(quantile([1] * 8 + [None] * 2, .9))
        self.assertEqual(quantile([1] * 9 + [None], .9), 1)
        self.assertIsNone(quantile([None], .5))

    def test_unpaired_data(self):
        from pace_report import validate
        with self.assertRaises(ValueError):
            validate([])
        row = dict(run='1', players='4', cohort='new', unit='A', arm='base')
        with self.assertRaises(ValueError):
            validate([row, row])
        with self.assertRaises(ValueError):
            validate([row])

    def test_supply(self):
        log = subprocess.check_output(['lune', 'run', 'tests/paceSupply.luau',
                                       '8311', '2', '--packaged'], text=True)
        lines = [line for line in log.splitlines() if line.startswith('race,')]
        self.assertEqual(len(lines), 24)
        for line in lines:
            _, n, load, direct, stored, left, arrived, attempts = line.split(',')
            self.assertEqual(int(direct) + int(stored) + int(left), 3)
            self.assertLessEqual(int(arrived), int(attempts))
            self.assertEqual(int(n), int(attempts))

    def test_matched_sessions(self):
        with tempfile.TemporaryDirectory() as tmp:
            path = Path(tmp) / 'sessions.csv'
            cmd = ['lune', 'run', 'tests/pace.luau', '8311', '2', str(path), '--packaged']
            subprocess.run(cmd, check=True)
            data = path.read_bytes()
            subprocess.run(cmd, check=True)
            self.assertEqual(data, path.read_bytes())
            subprocess.run(cmd + ['--jitter'], check=True)
            self.assertNotEqual(data, path.read_bytes(), 'missing departure sensitivity')
            path.write_bytes(data)
            with path.open() as f:
                rows = list(csv.DictReader(f))
        self.assertEqual(len(rows), 2 * 3 * 2 * (4 + 8 + 12))
        pairs = {}
        for row in rows:
            key = tuple(row[k] for k in ('run', 'players', 'cohort', 'unit'))
            pairs.setdefault(key, set()).add(row['arm'])
            self.assertLessEqual(int(row['net30']), int(row['net60']))
            self.assertLessEqual(int(row['full']), int(row['trips']))
            self.assertTrue(0 <= float(row['wait']) < 3600)
            self.assertEqual(int(row['deaths']), 0)
            self.assertTrue(0 <= int(row['choices']) <= (2 if row['arm'] == 'B' else 0))
            self.assertGreaterEqual(int(row['cash']), 0)
            self.assertLessEqual(int(row['zero']), int(row['trips']))
            for purchase, ready in [('sword','readySword'), ('bag','readyBag')]:
                if row[purchase]:
                    self.assertLessEqual(float(row[ready]), float(row[purchase]))
            if row['bag']:
                self.assertLessEqual(float(row['sword']), float(row['bag']))
            self.assertEqual(int(row['net60']), int(row['cash']) + 4500 * bool(row['sword'])
                             + 6500 * bool(row['bag']))
        self.assertEqual(len(pairs), 96)
        self.assertTrue(all(v == {'base', 'A', 'B'} for v in pairs.values()))


if __name__ == '__main__':
    unittest.main()
