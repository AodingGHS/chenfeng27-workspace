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
from unittest.mock import patch

from stage_inputs import keys, root, target
from prepare_profile import verify

NAME = f"ios-{target['version']}-{target['build']}"
PROFILE = root.parent/"device-repos/UniXNU-chenfeng27/profiles/os"/NAME
DEST = root.parent/"build-logs/sm8635"/NAME
NATIVE = "build/xnu/ios-obj/DEVELOPMENT_ARM64_BCM2837/mach.development.bcm2837.unstripped.noctf"


def validate_identity(board, pin):
    expected = {k: target[k] for k in ("product", "version", "build", "device_class",
                                       "chip_id", "board_id", "url")}
    expected["fetch"] = list(keys)
    if board["ipsw"] != expected or board["board"]["os_profile"] != NAME:
        raise ValueError("unexpected firmware identity")
    if board["os"]["arch"] != target["arch"] or board["os"]["name"] != NAME:
        raise ValueError("unexpected OS profile")
    if board["kernel"]["prelink"] != {"kernelcache_sha256": pin, "kernel": NATIVE}:
        raise ValueError("kernel identity or prelink settings changed")
    if {"root", "payload", "adt"} & board.keys() or "ipad" in json.dumps(board).lower():
        raise ValueError("unexpected image, ADT or reference board settings")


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
    for key, value in (("product", "iPad17,3"), ("device_class", "j820ap"),
                       ("kernelcache_sha256", "0"*64), ("regression_policy", "unreviewed")):
        bad = copy.deepcopy(board)
        section = bad["ipsw"] if key in bad["ipsw"] else bad["kernel"]["prelink"]
        section[key] = value
        try:
            validate_identity(bad, pin)
        except ValueError:
            continue
        raise RuntimeError("failed to detect changed "+key)
    crypto = [line for line in config.splitlines() if line.startswith("CONFIG_XNU_CRYPTO_BOOTSTRAP=")]
    if crypto != ['CONFIG_XNU_CRYPTO_BOOTSTRAP="source"']:
        raise ValueError("ambiguous crypto configuration")
    return dict(device_class=target["device_class"], build=target["build"], arch=target["arch"],
                kernelcache_sha256=pin, manifest_verified=list(keys), identity_negative_tests=4,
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
        with patch.dict(os.environ, UNIXNU_ROOT=str(stage)):
            import check_sm8635
            check_sm8635.main(profile=NAME, destination=destination, checkout=repo,
                              validate=validator, audit=audit)


if __name__ == "__main__":
    main()
