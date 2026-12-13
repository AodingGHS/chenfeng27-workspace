import unittest
from check_mr2 import MR, reconcile


class MR2Tests(unittest.TestCase):
    photo = (MR / "photo.txt").read_text(encoding="utf-8")

    def test_counts_and_window(self):
        data = reconcile(self.photo)
        rows = {x["label"]: x for x in data["rows"]}
        self.assertEqual(data["gap_type7_bytes_by_mode"],
                         {"no-map": 75264 * 1024, "reusable": 176 << 20})
        self.assertEqual(data["gap_undescribed_bytes"], 384 * 1024)
        self.assertEqual(data["fixed_type7_bytes"], 255488 * 1024)
        self.assertEqual(data["other_fixed_count"], 36)
        self.assertEqual(rows["HYP"]["covered_bytes"], 0)
        self.assertEqual(rows["OLD-XNU"]["type7_bytes"], 8 << 30)
        self.assertEqual(rows["AND-CMA"]["demura_bytes"], 18 << 20)
        self.assertEqual(rows["AND-TA"]["demura_bytes"], 25 << 20)
        self.assertFalse(any(r["runtime"] for r in rows.values()))

    def test_reject_bad_input(self):
        for old, new in [("MR2 END", "missing"), ("hits=0", "hits=1"),
                         ("0 18 0", "0 80 0"), ("14336", "14340"),
                         ("02 SYNC", "02 HYP"), ("384 0", "380 0")]:
            with self.subTest(old=old):
                with self.assertRaises(ValueError):
                    reconcile(self.photo.replace(old, new, 1))


if __name__ == "__main__":
    unittest.main()
