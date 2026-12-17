"""Exercise the actual SM8635 board with the iPhone OS profile in an isolated CLI tree."""
import copy
import hashlib
import json
import os
from pathlib import Path
import shutil
import struct
import tempfile
import tomllib

from stage_inputs import keys, root, target
from prepare_profile import verify

NAME = f"ios-{target['version']}-{target['build']}"
PROFILE = root.parent/"device-repos/UniXNU-chenfeng27/profiles/os"/NAME
DEST = root.parent/"build-logs/sm8635"/NAME
NATIVE = "build/xnu/ios-obj/DEVELOPMENT_ARM64_BCM2837/mach.development.bcm2837.unstripped.noctf"
TOOL = "scripts/prelink-logged.py"
REGRESSION_POLICY = "kits/chenfeng27/prelink-regression.json"
EXTRA_ARGS = ["--fileset-reference",
              "build/xnu/fileset-reference/mach.release.bcm2837.unstripped.noctf",
              "--allow-missing"]
ROOTS = [
    "com.apple.AppleFSCompression.AppleFSCompressionTypeZlib",
    "com.apple.driver.AppleARMPlatform",
    "com.apple.driver.AppleARMWatchdogTimer",
    "com.apple.driver.AppleAudioClockLibs",
    "com.apple.driver.AppleEffaceableStorage",
    "com.apple.driver.AppleIISController",
    "com.apple.driver.AppleM2ScalerCSCDriver",
    "com.apple.driver.AppleMobileFileIntegrity",
    "com.apple.driver.ApplePMGR",
    "com.apple.driver.IODARTFamily",
    "com.apple.filesystems.apfs",
    "com.apple.iokit.CoreAnalyticsFamily",
    "com.apple.iokit.IOAVFamily",
    "com.apple.iokit.IOAudio2Family",
    "com.apple.iokit.IOCECFamily",
    "com.apple.iokit.IOCryptoAcceleratorFamily",
    "com.apple.iokit.IOGPUFamily",
    "com.apple.iokit.IOHDCPFamily",
    "com.apple.iokit.IOMobileGraphicsFamily",
    "com.apple.iokit.IOReportFamily",
    "com.apple.iokit.IOSlowAdaptiveClockingFamily",
    "com.apple.iokit.IOStorageFamily",
    "com.apple.iokit.IOSurface",
    "com.apple.kec.Libm",
    "com.apple.kec.corecrypto",
    "com.apple.kext.AppleMatch",
    "com.apple.kext.CoreTrust",
    "com.apple.security.AppleImage4",
    "com.apple.security.sandbox",
    "com.apple.iokit.IOHIDFamily",
    "com.apple.iokit.IOHIDEventDriver",
]
# Every field of the resolved prelink table is pinned; a missing field, an extra field or any
# changed value (tool, arguments, policy, roots, kernel path or kernelcache digest) is rejected.
EXPECTED_PRELINK_FIELDS = ("kernel", "kernelcache_sha256", "roots", "extra_args", "tool",
                           "regression_policy")


def expected_prelink(pin):
    return {
        "kernel": NATIVE,
        "kernelcache_sha256": pin,
        "roots": list(ROOTS),
        "extra_args": list(EXTRA_ARGS),
        "tool": TOOL,
        "regression_policy": REGRESSION_POLICY,
    }


def validate_identity(board, pin):
    expected = {k: target[k] for k in ("product", "version", "build", "device_class",
                                       "chip_id", "board_id", "url")}
    expected["fetch"] = list(keys)
    if board["ipsw"] != expected or board["board"]["os_profile"] != NAME:
        raise ValueError("unexpected firmware identity")
    if board["os"]["arch"] != target["arch"] or board["os"]["name"] != NAME:
        raise ValueError("unexpected OS profile")
    prelink = board["kernel"]["prelink"]
    if not isinstance(prelink, dict) or set(prelink) != set(EXPECTED_PRELINK_FIELDS):
        raise ValueError("kernel identity or prelink settings changed")
    if prelink != expected_prelink(pin):
        raise ValueError("kernel identity or prelink settings changed")
    if {"root", "payload", "adt"} & board.keys() or "ipad" in json.dumps(board).lower():
        raise ValueError("unexpected image, ADT or reference board settings")


def negative_identity_tests(board, pin):
    mutations = {
        "wrong_product": lambda b: b["ipsw"].__setitem__("product", "iPad17,3"),
        "wrong_device_class": lambda b: b["ipsw"].__setitem__("device_class", "j820ap"),
        "wrong_kernelcache_sha256": lambda b: b["kernel"]["prelink"].__setitem__(
            "kernelcache_sha256", "0" * 64),
        "wrong_tool": lambda b: b["kernel"]["prelink"].__setitem__("tool", "scripts/other.py"),
        "wrong_extra_args": lambda b: b["kernel"]["prelink"].__setitem__(
            "extra_args", ["--allow-missing"]),
        "wrong_roots": lambda b: b["kernel"]["prelink"].__setitem__(
            "roots", list(ROOTS[:-1]) + ["com.example.extra"]),
        "wrong_kernel": lambda b: b["kernel"]["prelink"].__setitem__(
            "kernel", "build/xnu/other/mach.noctf"),
        "wrong_regression_policy": lambda b: b["kernel"]["prelink"].__setitem__(
            "regression_policy", "unreviewed"),
        "extra_prelink_field": lambda b: b["kernel"]["prelink"].__setitem__("unexpected", True),
        "missing_tool": lambda b: b["kernel"]["prelink"].pop("tool"),
    }
    for label, mutate in mutations.items():
        bad = copy.deepcopy(board)
        mutate(bad)
        try:
            validate_identity(bad, pin)
        except ValueError:
            continue
        raise RuntimeError("failed to detect " + label)
    return len(mutations)


def validate(board, config):
    folder = root/"inputs"/target["build"]/target["device_class"]
    verify(folder)
    data = (folder/"kernelcache.decompressed").read_bytes()
    magic, cpu, subtype, kind = struct.unpack_from("<4I", data)
    if (magic, cpu, subtype & 0xffffff, kind) != (0xfeedfacf, 0x100000c, 2, 12):
        raise ValueError("expected arm64e MH_FILESET")
    pin = hashlib.sha256(data).hexdigest()
    inputs = tomllib.loads((root/"iphone-inputs.toml").read_text())
    if inputs["ipsw"] != board["ipsw"] or inputs["kernel"]["prelink"]["kernelcache_sha256"] != pin:
        raise ValueError("iPhone input pins have changed")
    validate_identity(board, pin)
    negative_tests = negative_identity_tests(board, pin)
    crypto = [line for line in config.splitlines() if line.startswith("CONFIG_XNU_CRYPTO_BOOTSTRAP=")]
    if crypto != ['CONFIG_XNU_CRYPTO_BOOTSTRAP="source"']:
        raise ValueError("ambiguous crypto configuration")
    return dict(device_class=target["device_class"], build=target["build"], arch=target["arch"],
                kernelcache_sha256=pin, manifest_verified=list(keys),
                identity_negative_tests=negative_tests, strict_profile_passed=True,
                kernel_built=False, prelink_verified=False)


def main(*, audit=None, destination=DEST, validator=validate):
    repo = Path(os.getenv("UNIXNU_ROOT", Path.home()/"UniXNU-fork")).resolve()
    with tempfile.TemporaryDirectory() as tmp:
        stage = Path(tmp)
        # UniXNU resolves OS profiles relative to the CLI package. Leave the checkout unchanged.
        shutil.copytree(repo/"scripts/unixnu", stage/"scripts/unixnu",
                        ignore=shutil.ignore_patterns("__pycache__"))
        shutil.copyfile(repo/"unixnu", stage/"unixnu")
        for name in ("feeds.toml", "components.toml", "devices.toml", "patches", "kits"):
            (stage/name).symlink_to(repo/name)
        (stage/"profiles/os").mkdir(parents=True)
        (stage/"profiles/arch").symlink_to(repo/"profiles/arch")
        (stage/"profiles/os"/NAME).symlink_to(PROFILE)
        import check_sm8635
        check_sm8635.main(profile=NAME, destination=destination, checkout=repo,
                          validate=validator, audit=audit, repo_root=stage)


if __name__ == "__main__":
    main()
