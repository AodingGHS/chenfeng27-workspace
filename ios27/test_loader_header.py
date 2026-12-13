"""Regression checks on pinned local reference inputs, never execute an image."""
import unittest
from check_loader_header import run
from check_mr3 import measure_mr3


class LoaderTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.result = run()

    def test_stock_reference_only(self):
        r = self.result
        self.assertEqual(r["stock_xnu"], "13432.2.10")
        self.assertFalse(r["version_matches"])
        s = r["stock_reference"]
        self.assertEqual(s["root_offset"],"0x4000")
        self.assertFalse(s["parser_accepted"])
        self.assertFalse(s["member_entry_executable"])
        self.assertFalse(s["entries_match"])
        self.assertNotIn("start",s)

    def test_older_controls(self):
        old = self.result["legacy_controls"]
        self.assertEqual(old[0]["start"],measure_mr3()["historical_offset"]["start"])
        self.assertEqual([x["offset"] for x in old],["0x7c000","0x1c8000"])
        for row in old:
            self.assertTrue(row["parser_accepted"])
            self.assertEqual(row["darwin"],"23.6.0")
            self.assertEqual(int(row["adt"]["darwinboot-memory-size"],16),8<<30)
            self.assertFalse(row["dram_base_matches_candidate"])
            self.assertEqual(int(row["tree_pa"],16)-int(row["args_pa"],16),4096)
            self.assertEqual(int(row["args_pa"],16)%16384,0)
        self.assertFalse(self.result["allocation_verified"])


if __name__ == "__main__":
    unittest.main()
