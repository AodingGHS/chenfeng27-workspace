"""Offline regression tests for the static comparison, independent of runtime RAM."""
import struct
import unittest

from check_memory import DSC, MU, choose, compare, framebuffer, mu_descriptors, region, root
from check_cfum import analyze, parse
from reservation_audit import audit, union_bytes


class MemoryTests(unittest.TestCase):
    def test_static_accounting(self):
        self.assertEqual(union_bytes([(20,30),(8,12),(10,20),(8,9)]),22)
        desc = mu_descriptors(MU.read_text())
        fixed = [(0xa7000000,0xa7400000,"ramoops"),(0xa6400000,0xa7000000,"wlan")]
        rows = compare(fixed, [d[:3] for d in reversed(desc)])
        for r in rows:
            r["mode"] = "no-map"
        result = audit(rows,[],desc)
        self.assertEqual(result["missing_union_bytes"],12*1024**2)
        self.assertEqual(result["mu_non_reserv_intersections"],["ramoops"])
        self.assertEqual(result["mu_overlaps"],[])
        self.assertEqual(result["historical_21H461"]["efi_type4"]["mu"],["DXE_Heap"])
        self.assertEqual([h["bytes"] for h in rows[0]["mu_descriptors"]],[1048576,3145728])

    @staticmethod
    def snapshot(*entries):
        blob = bytearray(12304)
        struct.pack_into("<4sIII",blob,0,b"CFUM",1,len(entries),24)
        for i, entry in enumerate(entries):
            struct.pack_into("<QQII",blob,16+24*i,*entry,0)
        return blob

    def test_snapshot_intersections(self):
        blob = self.snapshot((0xc22f1000,0x4000,4),(0x82600000,0x1000,7),(0x825ff000,0x1000,0))
        rows = compare([(0x82600000,0x82700000,"global_sync")],[])
        rows[0].update(mode="no-map",coverage="none")
        report = dict(fixed=rows,base_sha256="test",dtbo_sha256="test",mu_sha256="test")
        result = analyze(report,blob)
        self.assertEqual(result["type7_intersections"],["global_sync"])
        self.assertEqual(result["fixed"][0]["bytes_without_descriptor"],0xff000)
        self.assertEqual(len(result["fixed"][0]["intersections"]),1)
        self.assertEqual(parse(blob)[-1],(0xc22f1000,0xc22f5000,4))

    def test_snapshot_rejects_bad_input(self):
        bad_padding = self.snapshot((0,4096,4))
        bad_padding[-1] = 1
        for blob in (b"", bytes(12304), bad_padding, self.snapshot(),
                     self.snapshot((0,0,4)), self.snapshot((1,4096,4)),
                     self.snapshot((2**32,4096,7)), self.snapshot((4096,2**64-4096,4)),
                     self.snapshot((0,8192,7),(4096,4096,4))):
            with self.assertRaises(ValueError):
                parse(blob)

    def test_overlay_selection(self):
        image = (root / "out/dtbo_stock.img").read_bytes()
        self.assertEqual(choose(image, (614, 65536))[0], 1)
        self.assertEqual(choose(image, (632, 65536))[0], 0)
        with self.assertRaisesRegex(ValueError, "matching DTBO"):
            choose(image, (614, 65536), xiaomi=(10, 0))
        with self.assertRaisesRegex(ValueError, "table bounds"):
            choose(image[:96], (614, 65536))
        duplicate = bytearray(image)
        duplicate[32:64] = image[64:96]
        with self.assertRaisesRegex(ValueError, "matching DTBO"):
            choose(duplicate, (614, 65536))
        struct.pack_into(">I", duplicate, 36, 0)
        with self.assertRaisesRegex(ValueError, "entry bounds"):
            choose(duplicate, (614, 65536))

    def test_half_open_ranges(self):
        fixed = [region("fixed", 8, 12)]
        mu = [(0, 8, "left"), (9, 11, "a"), (10, 12, "b"), (12, 14, "c"),
              (16, 18, "d"), (20, 24, "right")]
        result, = compare(fixed, mu)
        self.assertEqual(result["mu_intersections"], ["a", "b", "c", "d"])
        self.assertEqual(result["outside_mu_ddr_rows"],
                         [["0x8", "0x9"], ["0xe", "0x10"], ["0x12", "0x14"]])
        with self.assertRaises(ValueError):
            region("wrap", 2**64-1, 2)

    def test_display_bounds(self):
        base = 0xe3940000
        end = base + 4944 * 2750
        dsc = DSC.read_text()
        self.assertEqual(framebuffer((base, end), dsc)["end_exclusive"], hex(end))
        with self.assertRaisesRegex(ValueError, "outside splash"):
            framebuffer((base, end-1), dsc)
        with self.assertRaisesRegex(ValueError, "display Width"):
            framebuffer((base, end), dsc.replace("1236", "1237"))


if __name__ == "__main__":
    unittest.main()
