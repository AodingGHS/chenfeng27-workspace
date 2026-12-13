import unittest
from check_mr3 import BASE, HERE, replay


class MR3Tests(unittest.TestCase):
    photo = (HERE/"photo.txt").read_text(encoding="utf-8")
    sample = (BASE/"android-20261214/root-adb.txt").read_text(encoding="utf-8-sig")

    def test_window(self):
        r = replay(self.photo,self.sample)
        self.assertEqual(r["descriptor_bytes"],9<<30)
        self.assertEqual(r["window_bytes"],8<<30)
        self.assertEqual(r["historical_offset"]["start"],"0x8c007c000")
        self.assertEqual(r["offset_count"],512)
        self.assertEqual(r["first_android_reservation"],"0xaeef00000")
        self.assertFalse(r["allocation_verified"])

    def test_bad_capture(self):
        for key, replacement in [("HITS=1","HITS=2"),("FULL","PARTIAL"),
                                 ("00000007 0","00000007 1"),("TYPE7=8388608","TYPE7=0"),
                                 ("0008C0000000","0008C0200000"),("000B00000000","000AC007C000")]:
            with self.subTest(key=key):
                self.assertIn(key,self.photo)
                with self.assertRaises(ValueError):
                    replay(self.photo.replace(key,replacement),self.sample)


if __name__=="__main__":
    unittest.main()
