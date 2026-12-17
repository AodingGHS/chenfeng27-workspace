"""Tests for ios27/derive_prelink_policy.py: record parsing, derivation and staleness detection."""
import json
import tempfile
import unittest
from pathlib import Path

from derive_prelink_policy import diff, derive, parse_record

RECORD = """\
prose before
===== prelink record: /tmp/kernel.json =====
missing\tcom.apple.driver.AppleARMPlatform\t0xfffffe0007f056e0\t1
stubbed\tcom.apple.security.sandbox\t0xfffffe000b5be330\t2
===== native_original_branches: 1 =====
branch\t__ZN25IOMobileFramebufferLegacyC2EPK11OSMetaClass
===== end of prelink record =====
trailing text
"""


class ParseRecordTests(unittest.TestCase):
    def test_parses_sites_and_branches(self):
        record = parse_record(RECORD)
        self.assertEqual(record["missing"], {"com.apple.driver.AppleARMPlatform":
                                             {"0xfffffe0007f056e0": 1}})
        self.assertEqual(record["stubbed"], {"com.apple.security.sandbox":
                                             {"0xfffffe000b5be330": 2}})
        self.assertEqual(record["branches"], ["__ZN25IOMobileFramebufferLegacyC2EPK11OSMetaClass"])

    def test_escaped_record_rejected(self):
        with self.assertRaises(ValueError):
            parse_record("no record here")

    def test_bad_count_rejected(self):
        bad = RECORD.replace("0xfffffe0007f056e0\t1\n", "0xfffffe0007f056e0\tx\n")
        with self.assertRaises(ValueError):
            parse_record(bad)

    def test_incomplete_or_out_of_range_address_rejected(self):
        for bad in ("0xZZ", "0x", "0x" + "f" * 17, "1234", "-0x1", "0x1g"):
            text = RECORD.replace("0xfffffe0007f056e0", bad)
            with self.subTest(bad=bad):
                with self.assertRaises(ValueError):
                    parse_record(text)

    def test_count_range_rejected(self):
        for bad in ("0", "-1", "4294967296", "+1"):
            text = RECORD.replace("0xfffffe0007f056e0\t1\n", "0xfffffe0007f056e0\t" + bad + "\n")
            with self.subTest(bad=bad):
                with self.assertRaises(ValueError):
                    parse_record(text)

    def test_declared_branch_count_must_match(self):
        missing_branch = RECORD.replace(
            "branch\t__ZN25IOMobileFramebufferLegacyC2EPK11OSMetaClass\n", "")
        with self.assertRaisesRegex(ValueError, "declares 1 but 0"):
            parse_record(missing_branch)
        extra_branch = RECORD.replace(
            "===== native_original_branches: 1 =====",
            "===== native_original_branches: 0 =====")
        with self.assertRaisesRegex(ValueError, "declares 0 but 1"):
            parse_record(extra_branch)
        no_header = RECORD.replace("===== native_original_branches: 1 =====\n", "")
        with self.assertRaises(ValueError):
            parse_record(no_header)
        duplicate_header = RECORD.replace(
            "===== native_original_branches: 1 =====",
            "===== native_original_branches: 1 =====\n===== native_original_branches: 1 =====")
        with self.assertRaises(ValueError):
            parse_record(duplicate_header)

    def test_duplicate_site_and_unknown_line_rejected(self):
        line = "missing\tcom.apple.driver.AppleARMPlatform\t0xfffffe0007f056e0\t1\n"
        with self.assertRaisesRegex(ValueError, "duplicate site"):
            parse_record(RECORD.replace(line, line + line))
        with self.assertRaises(ValueError):
            parse_record(RECORD.replace("===== end of prelink record =====",
                                        "garbage line\n===== end of prelink record ====="))


class DeriveTests(unittest.TestCase):
    def test_derive_keeps_observed_counts_and_retained_branches(self):
        record = parse_record(RECORD)
        policy = derive(record, pin="fa07057b", required=[
            "__ZN25IOMobileFramebufferLegacyC2EPK11OSMetaClass",
            "__ZN11IOHIDDevice10handleOpenEP9IOServicejPv"])
        self.assertEqual(policy["kernelcache_sha256"], "fa07057b")
        self.assertEqual(policy["missing"]["com.apple.driver.AppleARMPlatform"],
                         {"0xfffffe0007f056e0": 1})
        self.assertEqual(policy["stubbed"]["com.apple.security.sandbox"],
                         {"0xfffffe000b5be330": 2})
        self.assertEqual(policy["required_original_branches"],
                         ["__ZN25IOMobileFramebufferLegacyC2EPK11OSMetaClass"])


class DiffTests(unittest.TestCase):
    def setUp(self):
        self.record = parse_record(RECORD)

    def policy(self, **changes):
        base = derive(self.record, pin="fa07057b", required=[
            "__ZN25IOMobileFramebufferLegacyC2EPK11OSMetaClass"])
        base.update(changes)
        return base

    def test_matching_policy_has_no_differences(self):
        self.assertEqual(diff(self.policy(), self.policy()), [])

    def test_pin_mismatch_detected(self):
        current = self.policy(kernelcache_sha256="38e6d9fa")
        changes = diff(current, self.policy())
        self.assertTrue(any("kernelcache_sha256" in c for c in changes))

    def test_extra_site_detected(self):
        current = self.policy(missing={"com.apple.driver.AppleARMPlatform":
                                       {"0xfffffe0007f056e0": 1,
                                        "0xfffffe0007ffffc0": 1}})
        changes = diff(current, self.policy())
        self.assertTrue(any("0xfffffe0007ffffc0" in c for c in changes))

    def test_site_policy_allows_but_record_lacks_detected(self):
        current = self.policy(missing={"com.apple.driver.AppleARMPlatform":
                                       {"0xfffffe0007f056e0": 1}})
        wanted = self.policy()
        wanted["missing"] = {}
        changes = diff(current, wanted)
        self.assertTrue(any("0xfffffe0007f056e0" in c for c in changes))

    def test_required_branch_list_changes_detected(self):
        current = self.policy(required_original_branches=[
            "__ZN25IOMobileFramebufferLegacyC2EPK11OSMetaClass", "extra"])
        changes = diff(current, self.policy())
        self.assertTrue(any("required_original_branches" in c for c in changes))
        current = self.policy(required_original_branches=[])
        changes = diff(current, self.policy())
        self.assertTrue(any("required_original_branches" in c for c in changes))


class EndToEndTests(unittest.TestCase):
    def test_write_mode_roundtrip(self):
        import subprocess
        import sys
        with tempfile.TemporaryDirectory() as temp:
            record = Path(temp) / "prelink.log"
            record.write_text(RECORD)
            policy = Path(temp) / "policy.json"
            policy.write_text(json.dumps(derive(parse_record(RECORD), pin="fa07057b", required=[])))
            profile = Path(temp) / "profile.toml"
            profile.write_text(
                '[kernel.prelink]\nkernelcache_sha256 = "fa07057b"\n')
            done = subprocess.run(
                [sys.executable, "-B", str(Path(__file__).resolve().parent / "derive_prelink_policy.py"),
                 str(record), "--policy", str(policy), "--profile", str(profile), "--write"],
                capture_output=True, text=True)
            self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
            self.assertEqual(json.loads(policy.read_text())["kernelcache_sha256"], "fa07057b")


if __name__ == "__main__":
    unittest.main()
