import copy
import json
import unittest
from check_mr2 import BASE, MR, reconcile
from continuous_memory import BLOCK, PAGE, measure, scenario, verify


class ContinuousTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.android = json.loads((BASE/"android-20261214/root-memory.json").read_bytes())
        cls.row = reconcile((MR/"photo.txt").read_text(encoding="utf-8"))["rows"][13]
        cls.lo, cls.hi = verify(cls.row, cls.android)

    def test_inner_bounds(self):
        report = measure()
        self.assertEqual(report["offset_count"], 512)
        self.assertEqual(report["min_length"],8188 << 20)
        self.assertEqual(report["max_length"],8190 << 20)
        for offset in range(0, BLOCK, PAGE):
            case = scenario(self.lo,self.hi,offset)
            start = int(case["start"],16)
            end = int(case["end_exclusive"],16)
            self.assertGreaterEqual(start,self.lo)
            self.assertEqual(start % BLOCK,offset)
            self.assertEqual((end-start) % BLOCK,0)
            self.assertLessEqual(end,self.hi)
            self.assertGreater(end+BLOCK,self.hi)

    def test_same_mr2_different_descriptor_edges(self):
        # Both descriptors cover the full observation, with no overlap or gaps.
        offset = self.lo % BLOCK
        earlier = self.lo-offset
        first = scenario(earlier,self.hi,offset)
        second = scenario(self.lo,self.hi,offset)
        self.assertEqual(int(first["start"],16),self.lo)
        self.assertEqual(int(second["start"],16),self.lo+BLOCK)
        self.assertEqual(first["length"]-second["length"],BLOCK)

    def test_reject_bank_hole_and_reservation(self):
        d = copy.deepcopy(self.android)
        bank = next(r for r in d["memory_reg"] if r["start"]=="0x980000000")
        bank["start"] = hex(int(bank["start"],16)+PAGE)
        bank["bytes"] -= PAGE
        with self.assertRaises(ValueError):
            verify(self.row,d)
        d = copy.deepcopy(self.android)
        d["rows"][0].update(start=hex(self.hi-PAGE),end_exclusive=hex(self.hi))
        with self.assertRaises(ValueError):
            verify(self.row,d)

    def test_reject_incomplete_observation(self):
        for changes in (dict(runtime=True),dict(type7_bytes=0),dict(mask="0x81")):
            with self.assertRaises(ValueError):
                verify(dict(self.row,**changes),self.android)
        for offset in (-PAGE,1,BLOCK):
            with self.assertRaises(ValueError):
                scenario(self.lo,self.hi,offset)


if __name__ == "__main__":
    unittest.main()
