#!/usr/bin/env python3
"""P0-1 read-only image verifier.

Compares the live first-screen image set against FROZEN expectations (hardcoded below,
captured from the packaging/build records on 2026-12-14). It never copies, rewrites or
sends anything: every target is opened read-only.

Exit codes:
  0  every required entry present with the expected length and SHA-256
  1  at least one required entry missing, unreadable, wrong size or wrong digest
  2  usage / manifest problem

Usage:
  python3 build-logs/p0-1/verify.py                    # verify the workspace files
  python3 build-logs/p0-1/verify.py --json             # machine-readable output
  python3 build-logs/p0-1/verify.py --root DIR         # resolve relative paths under DIR
  python3 build-logs/p0-1/verify.py --only ID [--root DIR]
None of these options changes any file.
"""
import argparse
import hashlib
import json
import os
import sys
from pathlib import Path

WORKSPACE_WSL = "/mnt/e/新建文件夹 (2)"

# ---------------------------------------------------------------------------
# FROZEN expectations. Do NOT derive these from the live files: they are the
# audit trail for the A/B/C rounds and must stay fixed.
# ---------------------------------------------------------------------------
EXPECTED = [
    {
        "id": "uefi-clean",
        "path": "out/Mu-chenfeng-firstboot.img",
        "display": "out\\Mu-chenfeng-firstboot.img",
        "bytes": 1155072,
        "sha256": "8660508a1e5804a88040640767929e308a1cf760e68fc2ec329c379721caa250",
        "required": True,
        "role": "Mu UEFI boot image used by all three rounds",
    },
    {
        "id": "vendor-boot-current",
        "path": "out/vendor_boot-chenfeng27-firstboot.img",
        "display": "out\\vendor_boot-chenfeng27-firstboot.img",
        "bytes": 100663296,
        "sha256": "51a1764e63ef86c7230ffd178b0731177263f788d6607d7ff349fdf648525a3d",
        "required": True,
        "role": "vendor_boot round C (UNXNFAT1 packed, 29060032 -> 94286848)",
    },
    {
        "id": "cf-uefi-old",
        "path": "C:/cf/uefi.img",
        "display": "C:\\cf\\uefi.img",
        "bytes": 1155072,
        "sha256": "26b8576f2a2138dc2b8d733c50e46bb02c94558372980fbf6500a26d4655a352",
        "required": True,
        "role": "2026-12-11 copy of Mu-chenfeng-crumb2.img (not used in A/B/C)",
    },
    {
        "id": "cf-vb-old",
        "path": "C:/cf/vb-firstboot.img",
        "display": "C:\\cf\\vb-firstboot.img",
        "bytes": 100663296,
        "sha256": "924ad979c44271037e80ac166f663d4f92a0bb72fa9e2358744cdb80612a7c39",
        "required": True,
        "role": "2026-12-11 copy of vendor_boot-chenfeng-ipad-firstboot.img (Payloads/kernel.macho)",
    },
    {
        "id": "rollback-stock",
        "path": "C:/cf/restore/vendor_boot-stock.img",
        "display": "C:\\cf\\restore\\vendor_boot-stock.img",
        "bytes": 100663296,
        "sha256": "0bf4a80a28ee09168bcc5b99d56c07d0372dd6e2a1167b55f88a4950acecfdab",
        "required": True,
        "role": "stock rollback image",
    },
    {
        "id": "kernel-macho",
        "path": "out/firstboot/kernel.macho",
        "display": "out\\firstboot\\kernel.macho",
        "bytes": 93683712,
        "sha256": "170b7605cc7b96889707363df0a7f98b1a9a781312a76ca6410d30596cccc8b5",
        "required": True,
        "role": "iOS 27.0.1 24A446 arm64e kernel (private run 49175241607)",
    },
    {
        "id": "ramdisk-b-raw",
        "path": "out/firstboot/ramdisk2.img",
        "display": "out\\firstboot\\ramdisk2.img",
        "bytes": 94286848,
        "sha256": "33c552244791be6d279cb9498546f515b7feba2bcc4c6ba37715668db1835940",
        "required": True,
        "role": "round B raw FAT",
    },
    {
        "id": "unixnu-toml-B",
        "path": "out/firstboot/espsrc/EFI/UniXNU/unixnu.toml",
        "display": "out\\firstboot\\espsrc\\EFI\\UniXNU\\unixnu.toml",
        "bytes": 469,
        "sha256": "e7bb96c7e8644535f267f7900645f4599ecf47de086445ca20931bf3b18d1858",
        "required": True,
        "role": "round B config (type = xnu)",
    },
    {
        "id": "adt",
        "path": "build-logs/firstboot/kernel.macho.adt",
        "display": "build-logs\\firstboot\\kernel.macho.adt",
        "bytes": 10552,
        "sha256": "b1108217304cd0f68798cec5907fd0348c9b407368ca05f8450ed173393a100e",
        "required": True,
        "role": "Apple Device Tree",
    },
    {
        "id": "trustcache",
        "path": "ios27/inputs/24A446/d93ap/StaticTrustCache",
        "display": "ios27\\inputs\\24A446\\d93ap\\StaticTrustCache",
        "bytes": 91753,
        "sha256": "80b0364868ad73891fa1b1478617aed59d781425e8397c7dd969914afc0536e4",
        "required": True,
        "role": "iPhone 24A446 d93ap trust cache",
    },
    {
        "id": "ramdisk-a-raw",
        "path": "out/firstboot/ramdisk.img",
        "display": "out\\firstboot\\ramdisk.img",
        "bytes": 94187008,
        "sha256": "917f24d5040adeb01b20f0789b25030e27288f2dbf9e0a4d2b458ad0426c1d9e",
        "required": False,
        "role": "round A raw FAT (evidence only)",
    },
    {
        "id": "ramdisk-c-packed",
        "path": "out/firstboot/ramdisk2-paked.ramdisk",
        "display": "out\\firstboot\\ramdisk2-paked.ramdisk",
        "bytes": 29060032,
        "sha256": "08fde453257e11e82952ea060cedefb8fd2d445be4cfdd0400b63ae4cea00983",
        "required": False,
        "role": "round C packed ramdisk (evidence only)",
    },
]

# The three rounds all wrote the same vendor_boot path; only C's bytes survive.
ROUND_VENDOR_BOOT = {
    "A": "bf819d6388e2cb1e386d5ef4fe8df2a3442737196d9288cceb3ccf16771f84ae",
    "B": "04039b68e12c893d313e7bc511258c3b4a9fbb2be7fc3c16013b5279a969f050",
    "C": "51a1764e63ef86c7230ffd178b0731177263f788d6607d7ff349fdf648525a3d",
}


def resolve(root: Path, path: str) -> Path:
    """Map a manifest path to a local filesystem path without touching the file."""
    p = Path(path)
    if p.is_absolute():
        return p
    if path.startswith("C:/") or path.startswith("c:/"):
        return Path("/mnt/c") / path[3:]
    return root / path


def measure(path: Path) -> dict:
    """Read-only length + SHA-256. Never creates, truncates or writes the target."""
    if not path.exists():
        return {"state": "missing"}
    if not path.is_file():
        return {"state": "not-a-file"}
    try:
        size = path.stat().st_size
        digest = hashlib.sha256()
        with path.open("rb") as fh:          # read-only open
            for chunk in iter(lambda: fh.read(1 << 20), b""):
                digest.update(chunk)
        return {"state": "ok", "bytes": size, "sha256": digest.hexdigest()}
    except OSError as exc:
        return {"state": "unreadable", "error": str(exc)}


def verify(root: Path, only: str | None) -> list[dict]:
    rows = []
    for entry in EXPECTED:
        if only and entry["id"] != only:
            continue
        path = resolve(root, entry["path"])
        got = measure(path)
        if got["state"] != "ok":
            status = got["state"]
        elif got["bytes"] != entry["bytes"]:
            status = "size-mismatch"
        elif got["sha256"] != entry["sha256"]:
            status = "digest-mismatch"
        else:
            status = "match"
        rows.append({
            "id": entry["id"],
            "path": str(path),
            "display": entry["display"],
            "required": entry["required"],
            "role": entry["role"],
            "expected_bytes": entry["bytes"],
            "expected_sha256": entry["sha256"],
            "actual_bytes": got.get("bytes"),
            "actual_sha256": got.get("sha256"),
            "status": status,
        })
        if path.is_absolute() and root != Path(WORKSPACE_WSL) and not str(path).startswith("/mnt/c"):
            # when --root is used, record how the path resolved for the test
            rows[-1]["resolved_from_root"] = True
    return rows


def classify_round(rows: list[dict]) -> dict:
    row = next((r for r in rows if r["id"] == "vendor-boot-current"), None)
    if row is None or row["status"] == "missing":
        return {"state": "missing"}
    digest = row["actual_sha256"]
    for name, expected in ROUND_VENDOR_BOOT.items():
        if digest == expected:
            return {"state": "match-round", "round": name}
    return {"state": "unrecognised", "sha256": digest}


def main() -> int:
    ap = argparse.ArgumentParser(description="P0-1 read-only image verifier")
    ap.add_argument("--root", default=WORKSPACE_WSL, help="root for relative paths")
    ap.add_argument("--only", default=None, help="verify a single entry id")
    ap.add_argument("--json", action="store_true", help="emit JSON")
    args = ap.parse_args()

    root = Path(args.root)
    if not root.is_dir():
        print(f"verify: root not found: {root}", file=sys.stderr)
        return 2
    rows = verify(root, args.only)
    if not rows:
        print(f"verify: no entry matches --only {args.only!r}", file=sys.stderr)
        return 2
    round_info = classify_round(rows) if not args.only else {"state": "skipped"}

    failed = [r for r in rows if r["required"] and r["status"] != "match"]
    result = {
        "root": str(root),
        "sampled_at": __import__("datetime").datetime.now().astimezone().isoformat(timespec="seconds"),
        "vendor_boot_round": round_info,
        "entry_count": len(rows),
        "failed_required": [r["id"] for r in failed],
        "ok": not failed,
        "entries": rows,
    }
    if args.json:
        print(json.dumps(result, ensure_ascii=False, indent=2))
    else:
        print(f"root: {root}")
        print(f"vendor_boot round: {round_info}")
        for r in rows:
            flag = "OK  " if r["status"] == "match" else ("WARN" if not r["required"] else "FAIL")
            print(f"  [{flag}] {r['id']:20s} {r['status']:16s} {r['display']}")
        print("RESULT:", "PASS" if result["ok"] else "FAIL")
    return 0 if result["ok"] else 1


if __name__ == "__main__":
    sys.exit(main())
