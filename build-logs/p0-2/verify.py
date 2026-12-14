#!/usr/bin/env python3
"""P0-2 read-only verifier for the chenfeng 16 MiB menu baseline.

Checks, without modifying anything:
  * the three baseline files exist with the FROZEN lengths and SHA-256 below;
  * vendor_boot-chenfeng.img is VNDRBOOT v4/4096 with a 16 MiB ramdisk at 0x1000000
    and every section inside the partition;
  * the ramdisk embedded in the vendor_boot is byte-identical to chenfeng-payload.img;
  * the payload is FAT16 per its BPB (2 FATs, 127 sectors/FAT, 32481 clusters);
  * /EFI/UniXNU/unixnu.toml parses to title CHENFENG-TEST, default payload-ok,
    timeout 20, entry payload-ok = action reset, and the entry title.

Exit codes: 0 all checks pass; 1 any file/geometry/config check fails; 2 usage.

Usage:
  python3 build-logs/p0-2/verify.py                 # check the workspace set
  python3 build-logs/p0-2/verify.py --json
  python3 build-logs/p0-2/verify.py --root DIR      # resolve relative paths under DIR
  python3 build-logs/p0-2/verify.py --only ID
"""
import argparse
import hashlib
import json
import struct
import sys
from pathlib import Path

WORKSPACE_WSL = "/mnt/e/新建文件夹 (2)"

# ---------------------------------------------------------------------------
# FROZEN expectations (captured 2026-12-14 from the P0-2 task snapshot and the
# live files; do not regenerate them from whatever is on disk later).
# ---------------------------------------------------------------------------
EXPECTED = [
    {
        "id": "history-uefi",
        "path": "out/Mu-chenfeng-diag.img",
        "bytes": 1155072,
        "sha256": "fd4ee9f6a74f47675fba20536bf290d89d852d94ba640459d1144598627fb207",
        "role": "historical Mu UEFI (Dec 11 build; the Dec 10 success firmware bytes are lost)",
        "required": True,
    },
    {
        "id": "history-vendor-boot",
        "path": "out/vendor_boot-chenfeng.img",
        "bytes": 100663296,
        "sha256": "ad4309b8385076fd43df4f5d38edb0c5810915e24ffbb0af9e688ba38246d9f9",
        "role": "vendor_boot that carries the 16 MiB FAT16 ramdisk at 0x1000000",
        "required": True,
    },
    {
        "id": "history-payload",
        "path": "out/chenfeng-payload.img",
        "bytes": 16777216,
        "sha256": "61b951f06e39304c1030db510052b52323e2880c9bb8fe82437bac95bd00441c",
        "role": "16 MiB FAT16 menu payload (CHENFENG-TEST)",
        "required": True,
    },
    {
        "id": "true-stock",
        "path": "out/vendor_boot.img",
        "bytes": 100663296,
        "sha256": "0bf4a80a28ee09168bcc5b99d56c07d0372dd6e2a1167b55f88a4950acecfdab",
        "role": "the true stock vendor_boot (ramdisk 36 MiB @ 0x1000000) — the correct stock basis",
        "required": False,
    },
    {
        "id": "current-c-round",
        "path": "out/vendor_boot-chenfeng27-firstboot.img",
        "bytes": 100663296,
        "sha256": "51a1764e63ef86c7230ffd178b0731177263f788d6607d7ff349fdf648525a3d",
        "role": "current C-round vendor_boot (ramdisk 27.7 MiB @ 0x2000000) — the failing candidate",
        "required": False,
    },
]

VENDOR_BOOT_EXPECT = dict(version=4, page=4096, ramdisk=16777216, address=0x1000000)
FAT_EXPECT = dict(bps=512, spc=1, reserved=1, fats=2, sectors_per_fat=127, total_sectors=32768,
                  clusters=32481, kind="FAT16")
CONFIG_PATH = ["EFI", "UniXNU", "unixnu.toml"]
CONFIG_EXPECT = dict(title="CHENFENG-TEST", default="payload-ok", timeout=20,
                     entry_id="payload-ok", entry_title="PAYLOAD OK - chenfeng ramdisk works",
                     entry_type="action", entry_action="reset")


def skip_abs(path: str) -> bool:
    return path.startswith("C:/") or path.startswith("c:/")


def resolve(root: Path, path: str) -> Path:
    if path.startswith("C:/") or path.startswith("c:/"):
        return Path("/mnt/c") / path[3:]
    p = Path(path)
    return p if p.is_absolute() else root / path


def measure(path: Path) -> dict:
    if not path.exists():
        return {"state": "missing"}
    if not path.is_file():
        return {"state": "not-a-file"}
    try:
        h = hashlib.sha256()
        with path.open("rb") as fh:          # read-only
            for chunk in iter(lambda: fh.read(1 << 20), b""):
                h.update(chunk)
        return {"state": "ok", "bytes": path.stat().st_size, "sha256": h.hexdigest()}
    except OSError as exc:
        return {"state": "unreadable", "error": str(exc)}


# --------------------------------------------------------------------------
# Minimal read-only FAT12/16/32 reader (BPB geometry, subdirectory walk, chain)
# --------------------------------------------------------------------------
def u16(b, o):
    return struct.unpack_from("<H", b, o)[0]


def u32(b, o):
    return struct.unpack_from("<I", b, o)[0]


class Fat:
    def __init__(self, volume: bytes):
        self.vol = volume
        self.bps = u16(volume, 11)
        self.spc = volume[13]
        self.reserved = u16(volume, 14)
        self.fats = volume[16]
        self.root_entries = u16(volume, 17)
        self.total = u16(volume, 19) or u32(volume, 32)
        self.spf = u16(volume, 22) or u32(volume, 36)
        self.root_dir_sectors = (self.root_entries * 32 + self.bps - 1) // self.bps
        self.fat_off = self.reserved * self.bps
        self.root_off = (self.reserved + self.fats * self.spf) * self.bps
        self.data_off = self.root_off + self.root_dir_sectors * self.bps
        self.cluster_bytes = self.spc * self.bps
        data_sectors = self.total - (self.reserved + self.fats * self.spf + self.root_dir_sectors)
        self.clusters = data_sectors // self.spc
        if self.clusters < 4085:
            self.kind = "FAT12"
        elif self.clusters < 65525:
            self.kind = "FAT16"
        else:
            self.kind = "FAT32"

    def geometry(self):
        return dict(bps=self.bps, spc=self.spc, reserved=self.reserved, fats=self.fats,
                    sectors_per_fat=self.spf, total_sectors=self.total,
                    clusters=self.clusters, kind=self.kind,
                    root_entries=self.root_entries)

    def next_cluster(self, cluster: int) -> int:
        if self.kind == "FAT16":
            return u16(self.vol, self.fat_off + cluster * 2)
        if self.kind == "FAT12":
            off = self.fat_off + cluster * 3 // 2
            value = u16(self.vol, off)
            return (value >> 4) if cluster & 1 else (value & 0xFFF)
        return u32(self.vol, self.fat_off + cluster * 4) & 0x0FFFFFFF

    def chain(self, start: int):
        cluster, seen = start, set()
        while 2 <= cluster < 0xFFF7:
            if cluster in seen:
                raise ValueError("cluster loop")
            seen.add(cluster)
            yield cluster
            cluster = self.next_cluster(cluster)

    def cluster_data(self, cluster: int) -> bytes:
        off = self.data_off + (cluster - 2) * self.cluster_bytes
        return self.vol[off:off + self.cluster_bytes]

    def read_file(self, entries_bytes: bytes, want: str) -> bytes:
        # entries_bytes: the directory content; find want (long or 8.3 name)
        lfn = []
        for off in range(0, len(entries_bytes) - 31, 32):
            e = entries_bytes[off:off + 32]
            if e[0] == 0x00:
                break
            if e[0] == 0xE5:
                lfn = []
                continue
            attr = e[11]
            if attr == 0x0F:
                chunk = (e[1:11] + e[14:26] + e[28:32]).decode("utf-16-le", "ignore")
                chunk = chunk.split("\0")[0].replace("\uFFFF", "")
                lfn.insert(0, chunk)
                continue
            short = (e[0:8].decode("ascii", "ignore").rstrip() +
                     ("." + e[8:11].decode("ascii", "ignore").rstrip() if e[8:11].strip() else ""))
            long_name = "".join(lfn) if lfn else ""
            lfn = []
            name = long_name or short
            if name.lower() == want.lower() or short.lower() == want.lower():
                first = u16(e, 26)
                size = u32(e, 28)
                out = bytearray()
                for c in self.chain(first):
                    out += self.cluster_data(c)
                # a directory entry carries size 0; return the whole chain then
                if attr & 0x10:
                    return bytes(out)
                return bytes(out[:size])
        raise FileNotFoundError(want)

    def lookup(self, parts):
        if self.root_dir_sectors:
            current = self.vol[self.root_off:self.root_off + self.root_dir_sectors * self.bps]
        else:
            current = b"".join(self.cluster_data(c) for c in self.chain(self.root_cluster))
        for i, part in enumerate(parts):
            raw = self.read_file(current, part)
            if i == len(parts) - 1:
                return raw
            # a directory: its data is a cluster chain
            current = raw
        raise FileNotFoundError("/".join(parts))


def parse_toml(text: str) -> dict:
    out = {}
    section = None
    for raw in text.splitlines():
        line = raw.strip()
        if not line or line.startswith("#"):
            continue
        if line.startswith("[[entry]]"):
            section = "entry"
            out.setdefault("entries", []).append({})
            continue
        if line.startswith("[") and line.endswith("]"):
            section = line.strip("[]")
            out[section] = {}
            continue
        if "=" not in line:
            continue
        key, value = line.split("=", 1)
        key, value = key.strip(), value.strip()
        if len(value) >= 2 and value[0] == '"' and value[-1] == '"':
            out_val = value[1:-1]
        else:
            try:
                out_val = int(value)
            except ValueError:
                out_val = value
        target = out["entries"][-1] if section == "entry" else out.setdefault(section or "", {})
        target[key] = out_val
    return out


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
        rows.append({"id": entry["id"], "path": str(path), "role": entry["role"],
                     "required": entry["required"], "expected_bytes": entry["bytes"],
                     "expected_sha256": entry["sha256"], "actual_bytes": got.get("bytes"),
                     "actual_sha256": got.get("sha256"), "status": status})
    return rows


def check_structure(root: Path, rows: list[dict]) -> list[dict]:
    """Header / FAT / config checks on the baseline pair."""
    checks = []

    def add(name, ok, detail=""):
        checks.append({"check": name, "ok": bool(ok), "detail": detail})

    vb = next(r for r in rows if r["id"] == "history-vendor-boot")
    pl = next(r for r in rows if r["id"] == "history-payload")
    vb_path, pl_path = Path(vb["path"]), Path(pl["path"])
    if vb["status"] == "missing" or pl["status"] == "missing":
        add("baseline files readable", False, "vendor_boot/payload missing; structural checks skipped")
        return checks
    try:
        vb_data = vb_path.read_bytes()
        pl_data = pl_path.read_bytes()
    except OSError as exc:
        add("baseline files readable", False, f"read failed: {exc}")
        return checks
    add("baseline files readable", True, f"vendor_boot={len(vb_data)} payload={len(pl_data)}")

    version, page = struct.unpack_from("<2I", vb_data, 8)
    address, ramdisk = struct.unpack_from("<2I", vb_data, 20)
    dtb, = struct.unpack_from("<I", vb_data, 2100)
    table_off = 28 + 2048 + 4 + 16 + 8 + 8
    tsize, tcount, tentry, bcs = struct.unpack_from("<4I", vb_data, table_off)
    align = lambda v, a=page: -(-v // a) * a
    dtb_start = align(page + ramdisk)
    table_start = align(dtb_start + dtb)
    bc_start = align(table_start + tsize)
    total = bc_start + bcs
    footer = vb_data[-64:]
    ok_meta = (vb_data[:8] == b"VNDRBOOT" and version == VENDOR_BOOT_EXPECT["version"]
               and page == VENDOR_BOOT_EXPECT["page"] and ramdisk == VENDOR_BOOT_EXPECT["ramdisk"]
               and address == VENDOR_BOOT_EXPECT["address"])
    add("vendor_boot header (v4/4096/16MiB@0x1000000)", ok_meta,
        f"v{version} page={page} ramdisk={ramdisk} addr={hex(address)}")
    add("sections inside the partition", total <= len(vb_data),
        f"content_end={total} partition={len(vb_data)}")
    add("AVBf footer", footer[:4] == b"AVBf", footer[:4].decode("latin1"))
    embedded = vb_data[page:page + ramdisk]
    add("embedded ramdisk == standalone payload", embedded == pl_data,
        hashlib.sha256(embedded).hexdigest()[:16])

    fat = Fat(pl_data)
    geo = fat.geometry()
    ok_fat = all(geo[k] == FAT_EXPECT[k] for k in
                 ("bps", "spc", "reserved", "fats", "sectors_per_fat", "total_sectors", "clusters", "kind"))
    add("payload FAT geometry", ok_fat, json.dumps(geo, sort_keys=True))
    try:
        raw = fat.lookup(CONFIG_PATH)
        cfg = parse_toml(raw.decode("utf-8", "replace"))
        entry = cfg["entries"][0] if cfg.get("entries") else {}
        ok_cfg = (cfg.get("ui", {}).get("title") == CONFIG_EXPECT["title"]
                  and cfg.get("boot", {}).get("default") == CONFIG_EXPECT["default"]
                  and cfg.get("boot", {}).get("timeout") == CONFIG_EXPECT["timeout"]
                  and entry.get("id") == CONFIG_EXPECT["entry_id"]
                  and entry.get("title") == CONFIG_EXPECT["entry_title"]
                  and entry.get("type") == CONFIG_EXPECT["entry_type"]
                  and entry.get("action") == CONFIG_EXPECT["entry_action"])
        add("config /EFI/UniXNU/unixnu.toml", ok_cfg,
            f"title={cfg.get('ui', {}).get('title')!r} default={cfg.get('boot', {}).get('default')!r} "
            f"timeout={cfg.get('boot', {}).get('timeout')} entry={entry.get('title')!r}/{entry.get('action')!r}")
    except (FileNotFoundError, ValueError) as exc:
        add("config /EFI/UniXNU/unixnu.toml", False, f"read failed: {exc}")
    return checks


def main() -> int:
    ap = argparse.ArgumentParser(description="P0-2 read-only baseline verifier")
    ap.add_argument("--root", default=WORKSPACE_WSL)
    ap.add_argument("--only", default=None)
    ap.add_argument("--json", action="store_true")
    args = ap.parse_args()
    root = Path(args.root)
    if not root.is_dir():
        print(f"verify: root not found: {root}", file=sys.stderr)
        return 2
    rows = verify(root, args.only)
    if not rows:
        print(f"verify: no entry matches --only {args.only!r}", file=sys.stderr)
        return 2
    checks = check_structure(root, rows) if not args.only else []
    failed_files = [r for r in rows if r["required"] and r["status"] != "match"]
    failed_checks = [c for c in checks if not c["ok"]]
    ok = not failed_files and not failed_checks
    result = {"root": str(root), "ok": ok,
              "failed_files": [r["id"] for r in failed_files],
              "failed_checks": [c["check"] for c in failed_checks],
              "files": rows, "structure": checks}
    if args.json:
        print(json.dumps(result, ensure_ascii=False, indent=2))
    else:
        print(f"root: {root}")
        for r in rows:
            print(f"  [{'OK  ' if r['status'] == 'match' else ('WARN' if not r['required'] else 'FAIL')}] "
                  f"{r['id']:20s} {r['status']:16s} {r['path']}")
        for c in checks:
            print(f"  [{'OK  ' if c['ok'] else 'FAIL'}] {c['check']}")
            if c["detail"]:
                print(f"         {c['detail']}")
        print("RESULT:", "PASS" if ok else "FAIL")
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
