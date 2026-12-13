"""Exercise the two saved captures without a connected phone."""
import json
import unittest
from check_android_memory import DEFAULT, analyze


class RuntimeTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.folder = DEFAULT/"android-20261214"
        cls.text = (cls.folder/"adb.txt").read_text(encoding="utf-8-sig")
        cls.stock = json.loads((DEFAULT/"memory.json").read_bytes())

    def test_repeat(self):
        first = analyze(self.text,self.stock)
        second = analyze((self.folder/"repeat.txt").read_text(encoding="utf-8-sig"),self.stock)
        for r in (first,second):
            r["meminfo_KiB"].pop("CmaFree")
            self.assertTrue(r["cma_matches"])
            self.assertEqual(len(r["attributes"]),60)
            self.assertEqual(r["meminfo_KiB"]["CmaTotal"],548*1024)
            self.assertFalse(r["mu_efi_verified"] or r["runtime_addresses_verified"])
        self.assertEqual(first,second)

    def test_missing_node(self):
        with self.assertRaisesRegex(ValueError,"different node"):
            analyze(self.text.replace("NODE global_sync_region@82600000","NODE missing"),self.stock)

    def test_flag_mismatch(self):
        with self.assertRaisesRegex(ValueError,"flag mismatch"):
            analyze(self.text.replace("\nno-map\n","\nreusable\n",1),self.stock)

    def test_page_counts(self):
        with self.assertRaisesRegex(ValueError,"zone mismatch"):
            analyze(self.text.replace("561152 kB","561153 kB"),self.stock)

    def test_cma_mismatch(self):
        stock = json.loads((DEFAULT/"memory.json").read_bytes())
        stock["dynamic"][0]["size"] = "0x1000"
        self.assertFalse(analyze(self.text,stock)["cma_matches"])


if __name__=="__main__":
    unittest.main()
