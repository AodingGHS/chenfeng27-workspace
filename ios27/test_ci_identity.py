import tomllib
import unittest
from check_ci_identity import LOG, NAME, PROFILE, audit


class IdentityTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.log = LOG.read_text(encoding="utf-8-sig")
        cls.iphone = tomllib.loads((PROFILE/"profile.toml").read_text())["ipsw"]["url"]

    def test_saved_run(self):
        r = audit(self.log)
        self.assertTrue(r["checks"]["sm8635"])
        self.assertTrue(r["checks"]["build_inputs"])
        self.assertTrue(r["checks"]["native_path"])
        self.assertFalse(r["checks"]["ipsw"])
        self.assertFalse(r["checks"]["profile"])
        # The board policy was re-derived for the iPhone target, so it now matches the pin even
        # though this historical log is still the iPadOS reference build.
        self.assertTrue(r["policy_matches"])
        self.assertFalse(r["log_matches_target"])

    def test_require_both_signals(self):
        old = next(x.split("== ipsw: remote ")[1].strip() for x in self.log.splitlines() if "== ipsw: remote " in x)
        url_only = self.log.replace(old,self.iphone)
        path_only = self.log.replace("ipados-27.0.1-24A446",NAME)
        for log in (url_only,path_only,""):
            self.assertFalse(audit(log)["log_matches_target"])
        synthetic = path_only.replace(old,self.iphone)
        self.assertTrue(audit(synthetic)["log_matches_target"])
        self.assertFalse(audit(synthetic)["prelink_verified"])
        self.assertFalse(audit(synthetic+"\n== ipsw: remote "+old)["log_matches_target"])
