"""Strict iPhone identity validation: all prelink fields are pinned; any drift is rejected."""
import copy
import unittest

from check_iphone import (EXTRA_ARGS, NAME, ROOTS, expected_prelink, negative_identity_tests,
                          target, keys, validate_identity)

PIN = "fa07057bf34f33af1ec26681ad0c87c13e5aaa548a300740eddb0e92876e5f95"


def sample_board():
    ipsw = {k: target[k] for k in ("product", "version", "build", "device_class",
                                   "chip_id", "board_id", "url")}
    ipsw["fetch"] = list(keys)
    return {
        "ipsw": ipsw,
        "board": {"os_profile": NAME},
        "os": {"arch": target["arch"], "name": NAME},
        "kernel": {"prelink": expected_prelink(PIN)},
    }


class StrictIdentityTests(unittest.TestCase):
    def test_positive_board_passes(self):
        validate_identity(sample_board(), PIN)
        self.assertEqual(len(expected_prelink(PIN)), 6)
        self.assertEqual(len(ROOTS), 31)
        self.assertEqual(expected_prelink(PIN)["extra_args"], EXTRA_ARGS)

    def test_negative_mutations_are_all_rejected(self):
        board = sample_board()
        self.assertEqual(negative_identity_tests(board, PIN), 10)
        for label, mutate in {
            "tool": lambda b: b["kernel"]["prelink"].__setitem__("tool", "scripts/other.py"),
            "args": lambda b: b["kernel"]["prelink"].__setitem__("extra_args", ["--allow-missing"]),
            "roots": lambda b: b["kernel"]["prelink"]["roots"].pop(),
            "digest": lambda b: b["kernel"]["prelink"].__setitem__("kernelcache_sha256", "0" * 64),
            "extra": lambda b: b["kernel"]["prelink"].__setitem__("extra", 1),
            "missing": lambda b: b["kernel"]["prelink"].pop("regression_policy"),
            "product": lambda b: b["ipsw"].__setitem__("product", "iPad17,3"),
        }.items():
            bad = copy.deepcopy(board)
            mutate(bad)
            with self.subTest(label=label):
                with self.assertRaises(ValueError):
                    validate_identity(bad, PIN)

    def test_order_and_duplicates_are_pinned(self):
        board = sample_board()
        board["kernel"]["prelink"]["roots"] = list(reversed(board["kernel"]["prelink"]["roots"]))
        with self.assertRaises(ValueError):
            validate_identity(board, PIN)
        board = sample_board()
        board["kernel"]["prelink"]["extra_args"].append("--allow-missing")
        with self.assertRaises(ValueError):
            validate_identity(board, PIN)


if __name__ == "__main__":
    unittest.main()
