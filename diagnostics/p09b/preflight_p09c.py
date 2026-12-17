"""Read-only preflight gate for P0-9C artifacts and reviewed tooling (no device access).

    python3 -B diagnostics/p09b/preflight_p09c.py

Checks the exact files that a future authorized P0-9C session would use:
  * P0-9B candidate vendor_boot (flash to vendor_boot_a) and its structural preservation
  * P0-8 60801 Mu UEFI boot image (temporary boot)
  * pre-experiment and stock rollback images, and the reviewed rollback tool
  * the verified P0-9B.1 layout report and rollback simulation report

It never invokes fastboot/adb and never writes into out/ or build-logs/.
"""
import hashlib
import json
import os
from pathlib import Path
import struct
import sys

D = Path(__file__).resolve().parent
W = D.parents[1]
FORK = Path.home() / "UniXNU-fork"
FORK_PIN = "9e4097e4e5b88fae1b818a27cfa5014da3ae4699"
CANDIDATE_DIR = W / "out/p09b-jk_wxey4"
CANDIDATE = CANDIDATE_DIR / "vendor_boot-chenfeng-p09b.img"
MANIFEST = CANDIDATE_DIR / "manifest.json"
PACK = D / "pack.py"
MU = W / "out/Mu-chenfeng-p08-keys.img"
PREEXPERIMENT = W / "out/vendor_boot-chenfeng-p07-fat96.img"
STOCK_CANDIDATES = [Path(r"C:\cf\restore\vendor_boot-stock.img") if os.name == "nt"
                    else Path("/mnt/c/cf/restore/vendor_boot-stock.img"),
                    W / "out/restore/vendor_boot-stock.img"]
ROLLBACK = W / "scripts/rollback-vendor-boot.py"
LAYOUT_REPORT = W / "out/p09b-layout-bc5lbhof/report.json"
ROLLBACK_REPORT = W / "out/p09b-rollback-4sd_nawb/report.json"

PINS = {
    "candidate": (CANDIDATE, "d3d13fe632feccaa636abf757cf17bebfbd349319d6c1e36f48b4adafe7ebf66",
                  100663296),
    "mu_60801": (MU, "fa1cea749bc8cd3ac772b47aac70d32587bd8be54f24ec9330c2a4706ba953a0",
                 1163264),
    "pre_experiment": (PREEXPERIMENT,
                       "2cb62ec6708dbcdafeb48e287eff9cd077ee3ed8e7db27d4427f82eee983db11",
                       100663296),
    "stock": (None, "0bf4a80a28ee09168bcc5b99d56c07d0372dd6e2a1167b55f88a4950acecfdab",
              100663296),
    "manifest": (MANIFEST, "000dfd87daa84bba3e5bdb703a11d1d8b6800297e3f45de870c0b097416a9c4e",
                 None),
    "pack.py": (PACK, "473e6bc0f8c7c6f6c7025e3b0f330e379803aef3733b8ee1a702cee292e98347",
                None),
    "rollback_script": (ROLLBACK, "2c412d39c8a3beecfb9f2c732ff0745c9bbc0c74606c943233638b8934006589",
                        None),
}


def require(ok, label):
    if not ok:
        raise ValueError(label)


def sha256_file(path):
    h = hashlib.sha256()
    with Path(path).open("rb") as f:
        for chunk in iter(lambda: f.read(4 << 20), b""):
            h.update(chunk)
    return h.hexdigest()


def check_file(label, path, sha, size=None):
    require(Path(path).is_file(), f"{label}: missing file {path}")
    if size is not None:
        require(Path(path).stat().st_size == size,
                f"{label}: size {Path(path).stat().st_size} != {size}")
    actual = sha256_file(path)
    require(actual == sha, f"{label}: sha256 {actual} != expected {sha}")
    return {"path": str(path), "sha256": actual, "bytes": Path(path).stat().st_size}


def find_stock():
    for path in STOCK_CANDIDATES:
        if path.is_file() and sha256_file(path) == PINS["stock"][1]:
            return path
    raise ValueError(f"stock rollback image missing or changed: {STOCK_CANDIDATES}")


def main():
    require(len(sys.argv) == 1, "no arguments expected")
    report = {"schema": "p09c-preflight-v1", "device_access": False, "checks": {}}

    # 1) Artifact hashes/sizes.
    for label, (path, sha, size) in PINS.items():
        if label == "stock":
            path = find_stock()
        report["checks"][label] = check_file(label, path, sha, size)
    stock = Path(report["checks"]["stock"]["path"])

    # 2) Manifest/pack identity and P0-9B.1/rollback verified reports.
    manifest = json.loads(MANIFEST.read_text())
    require(manifest["sha256"] == PINS["candidate"][1], "manifest candidate sha")
    require(manifest["image"] == CANDIDATE.name, "manifest image name")
    require(manifest["script_sha256"] == PINS["pack.py"][1], "manifest pack.py pin")
    require(manifest["payload"] == {
        "EFI/UniXNU/kernel.macho":
            "170b7605cc7b96889707363df0a7f98b1a9a781312a76ca6410d30596cccc8b5",
        "EFI/UniXNU/kernel.macho.adt":
            "e2a0a0077a9ccf2baa76cc1143cbfbd4271f2e89fc2068e82e5a90dd1ed7f9e4",
        "EFI/UniXNU/kernel.macho.trustcache":
            "d716524c9b09ac7f90aeef97b48f36509c51b3c58ef27d289b90475e12b932d7",
        "EFI/UniXNU/unixnu.toml":
            "e7bb96c7e8644535f267f7900645f4599ecf47de086445ca20931bf3b18d1858",
    }, "manifest payload pins")
    require(manifest["matrix"] == {"before_before": "NO_SLOT", "before_readback": "NO_SLOT",
                                   "readback_before": "INVALID_BUNDLE",
                                   "readback_readback": "ACCEPT"}, "manifest pairing matrix")
    layout = json.loads(LAYOUT_REPORT.read_text())
    require(layout["candidate"]["image_sha256"] == PINS["candidate"][1], "layout report candidate")
    require(layout["summary"]["all_cases_passed"] is True, "layout report not passed")
    require(layout["summary"]["verdict"] == "OFFLINE_EXAMPLE_FITS_RUNTIME_UNVERIFIED",
            "layout report verdict")
    rollback_report = json.loads(ROLLBACK_REPORT.read_text())
    require(rollback_report["rollback_script_sha256"] == PINS["rollback_script"][1],
            "rollback simulation script hash")
    require(rollback_report["summary"]["all_cases_passed"] is True, "rollback simulation not passed")
    report["checks"]["reports"] = {
        "layout": {"path": str(LAYOUT_REPORT), "sha256": sha256_file(LAYOUT_REPORT),
                   "verdict": layout["summary"]["verdict"]},
        "rollback": {"path": str(ROLLBACK_REPORT), "sha256": sha256_file(ROLLBACK_REPORT),
                     "cases": rollback_report["summary"]["cases"]},
    }

    # 3) Candidate vendor_boot structure against the stock base (same tool as pack.py).
    require(shutil_git(FORK, "rev-parse", "HEAD") == FORK_PIN, "fork revision")
    sys.path.insert(0, str(FORK / "scripts"))
    from unixnu import vendor_boot as vb
    cand = vb.parse(CANDIDATE.read_bytes())
    base = vb.parse(stock.read_bytes())
    for field in ("dtb", "bootconfig", "vbmeta", "ramdisk_address", "partition_bytes",
                  "table_count", "table_entry"):
        require(cand[field] == base[field], f"candidate {field} differs from stock")
    require(cand["header"][:24] + cand["header"][28:] ==
            base["header"][:24] + base["header"][28:], "candidate header changed outside ramdisk size")
    require(cand["footer"][:12] == base["footer"][:12] and cand["footer"][:4] == b"AVBf",
            "candidate AVB footer prefix differs")
    require(cand["table"][8:] == base["table"][8:], "candidate ramdisk table tail differs")
    require(struct.unpack_from("<II", cand["table"])[0] == len(cand["ramdisk"]),
            "candidate table size mismatch")
    require(len(cand["ramdisk"]) < 32 << 20, "candidate ramdisk exceeds 32 MiB budget")
    require(len(cand["ramdisk"]) == manifest["layout"]["ramdisk_bytes"],
            "candidate ramdisk size differs from manifest")
    report["checks"]["candidate_structure"] = {
        "ramdisk_bytes": len(cand["ramdisk"]),
        "ramdisk_address": hex(cand["ramdisk_address"]),
        "dtb_bytes": len(cand["dtb"]),
        "bootconfig_bytes": len(cand["bootconfig"]),
        "vbmeta_bytes": len(cand["vbmeta"]),
        "partition_bytes": cand["partition_bytes"],
        "header_only_ramdisk_size_changed": True,
        "footer_avbf_preserved": True,
        "table_tail_preserved": True,
    }

    # 4) Mu image basic Android boot v4 header.
    mu = MU.read_bytes()
    require(mu[:8] == b"ANDROID!" and struct.unpack_from("<I", mu, 40)[0] == 4,
            "Mu 60801 boot image header")
    report["checks"]["mu_header"] = {
        "magic": mu[:8].decode(), "header_version": struct.unpack_from("<I", mu, 40)[0],
        "kernel_size": struct.unpack_from("<I", mu, 8)[0],
    }

    # 5) Verify old first-screen image is not accidentally the candidate.
    old = W / "out/vendor_boot-chenfeng27-firstboot.img"
    if old.is_file():
        require(old.resolve() != CANDIDATE.resolve(), "candidate path collision")
        report["checks"]["excluded_old_firstboot"] = {
            "path": str(old), "sha256": sha256_file(old),
            "note": "旧首屏镜像（FAT32 SPC=8 几何不可挂载），只用于反例，不得用于 P0-9C",
        }
    report["summary"] = {
        "all_checks_passed": True, "device_tested": False, "runtime_verified": False,
        "candidate": str(CANDIDATE),
        "mu": str(MU),
        "rollback_pre_experiment": str(PREEXPERIMENT),
        "rollback_stock": str(stock),
        "note": "只核对文件、结构、既有报告与工具摘要；未连接手机、未调用 fastboot/adb、"
                "未证明运行时 UEFI 分配或 XNU 进入。真机执行仍需用户单独明确授权。",
    }
    print(json.dumps(report, indent=2, ensure_ascii=False))
    print("PASS preflight P0-9C artifacts and reviewed tooling (offline, no device access)")
    return 0


def shutil_git(repo, *args):
    import subprocess
    done = subprocess.run(["git", "-C", str(repo), *args], stdout=subprocess.PIPE,
                          stderr=subprocess.PIPE, text=True)
    if done.returncode != 0:
        raise RuntimeError(done.stderr[-300:])
    return done.stdout.strip()


if __name__ == "__main__":
    try:
        sys.exit(main())
    except Exception as error:
        print(f"FAIL preflight: {error}", file=sys.stderr)
        sys.exit(1)
