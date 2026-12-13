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
