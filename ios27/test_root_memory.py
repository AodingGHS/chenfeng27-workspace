"""Replay only the saved, memory-specific Android capture."""
import json
import unittest
from check_root_memory import analyze, DEFAULT, MIB


class RootTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.sample = (DEFAULT/"android-20261214/root-adb.txt").read_text(encoding="utf-8-sig")
        cls.reference = json.loads((DEFAULT/"memory.json").read_bytes())

    def test_reconcile(self):
        r=analyze(self.sample,self.reference)
        self.assertEqual(len(r["rows"]),58)
        self.assertEqual(r["zone_present_bytes"]-r["iomem_ram_bytes"],4096)
        self.assertEqual(r["old_window"]["ram_bytes"],8192*MIB)
        self.assertFalse(r["old_window"]["intersecting_nodes"])
        focus = [x for x in r["rows"] if x["focus"]]
        self.assertEqual(len(focus),9)
        self.assertEqual(sum(x["reserved_bytes"] for x in focus),176*MIB)
        self.assertEqual(sum(x["bytes"]-x["ram_bytes"] for x in focus),77463552)
        self.assertEqual(sorted(h["bytes"] for x in r["rows"] for h in x["mu"]
                                if h["name"]=="Display_Demura"),[18*MIB,25*MIB])
        self.assertFalse(r["mu_efi_verified"])

    def test_inconsistent_records(self):
        for before,after in [("0x00000000825fffff","0x00000000825ffffe"),
                            ("created CMA memory pool","missing pool"),
                            ("afe800000-affffffff : System RAM","afe800000-afffffffe : System RAM"),
                            ("PROP reserved-memory/qdss_apps_region@82800000/reusable","PROP other")]:
            with self.subTest(before=before):
                self.assertIn(before,self.sample)
                with self.assertRaises(ValueError):
                    analyze(self.sample.replace(before,after,1),self.reference)


if __name__=="__main__":
    unittest.main()
