"""Offline P09B. No device operations. Publish only after final-image readback."""
import hashlib
import json
import os
from pathlib import Path
import shutil
import struct
import sys
import tempfile

D = Path(__file__).resolve().parent
sys.path.insert(0, str(D.parent / "p09a"))
from check import A, T, W, IMAGE, MU, FORK, P8, require, run, digest, extract, compile_gate

SOURCE = W / "out/p09a-0hh8dkb6"
STOCK = Path("/mnt/c/cf/restore/vendor_boot-stock.img")
ROOT = Path.home() / "mu-silicium/Mu_Basecore"
MANIFEST = SOURCE / "manifest.json"
BASELINE = P8 / "p07.json"
PINS = {
    MANIFEST: "717a385cfb74d51bded58a752767cf7d5eed2b6eab1aa13fa07bb35b2b6e4038",
    STOCK: "0bf4a80a28ee09168bcc5b99d56c07d0372dd6e2a1167b55f88a4950acecfdab",
    IMAGE: "2cb62ec6708dbcdafeb48e287eff9cd077ee3ed8e7db27d4427f82eee983db11",
    MU: "fa1cea749bc8cd3ac772b47aac70d32587bd8be54f24ec9330c2a4706ba953a0",
}


def check_sources():
    for path, sha in PINS.items():
        require(digest(path) == sha, path.name)


def check_chunks(data):
    require(struct.unpack_from("<8sQII", data) == (b"UNXNFAT1", 96 << 20, 1 << 20, 96), "geometry")
    end = 24 + 96 * 8
    for i in range(96):
        offset, length = struct.unpack_from("<II", data, 24 + 8*i)
        require(offset == end and length >= 8 and offset + length <= len(data), f"chunk {i}")
        require(struct.unpack_from("<II", data, offset) == (length-8, 1 << 20), f"UEFI header {i}")
        end += length
        padding = -end % 8
        require(data[end:end+padding] == bytes(padding), f"padding {i}")
        end += padding
    require(end == len(data), "packed EOF")


def inventory(fat, directory, payload):
    run("fsck.fat", "-n", fat)
    with fat.open("rb") as f:
        b = f.read(512)
    u = lambda i, n: int.from_bytes(b[i:i+n], "little")
    require(fat.stat().st_size == u(32,4)*512 == 96 << 20, "FAT size")
    require(u(11,2) == 512 and b[13] == 2 and u(17,2) == u(22,2) == 0, "FAT32")
    require((u(32,4)-u(14,2)-b[16]*u(36,4))//2 == 97526, "clusters")
    require(extract(fat, directory) == payload, "all four EFI files")


def validate_layout(vb, base, image, layout):
    data = image.read_bytes()
    parts = vb.parse(data)
    for field in ("dtb", "bootconfig", "vbmeta", "ramdisk_address", "partition_bytes",
                  "table_count", "table_entry"):
        require(parts[field] == base[field], field)
    require(parts["header"][:24] == base["header"][:24] and
            parts["header"][28:] == base["header"][28:], "header")
    ram = parts["ramdisk"]
    require(len(ram) < 32 << 20, "P07 size budget")
    require(parts["table_count"] == 1 and parts["table"][8:] == base["table"][8:]
            and struct.unpack_from("<II", parts["table"]) == (len(ram), 0), "ramdisk table")
    at = layout["vbmeta_offset"]
    require(parts["vbmeta"] and at + len(parts["vbmeta"]) <= len(data)-64, "vbmeta range")
    require(struct.unpack_from(">QQQ", data, len(data)-52) == (at, at, len(parts["vbmeta"])), "footer")
    require(vb.pack(base, ram)[0] == data, "repack")
    check_chunks(ram)
    return ram


def build(tmp, stage, meta, old, vb, ramdisk):
    require(compile_gate(stage, tmp) == meta["gate"], "60801 host gate drift")
    base = vb.parse(STOCK.read_bytes())
    orig = vb.parse(IMAGE.read_bytes())["ramdisk"]
    check_chunks(orig)
    require(vb.pack(base, orig)[0] == IMAGE.read_bytes(), "reproduce P07 from stock")
    replay = stage / "host_replay"
    src = tmp / "original.ram"
    src.write_bytes(orig)
    require(digest(src) == old["packed_sha"], "original ramdisk")
    fat = tmp / "working.fat"
    run(replay, src, fat)
    require(digest(fat) == old["fat_sha"], "original FAT")
    inventory(fat, tmp / "before", meta["original"])
    print("PASS P07 reproduction and 60801 source", flush=True)
    for key in (A, T):
        run("mcopy", "-moi", fat, SOURCE / Path(key).name, "::/" + key)
    inventory(fat, tmp / "staged", meta["readback"])
    packed = tmp / "encoded.ram"
    ramdisk.encode(fat, packed, ROOT)
    image = tmp / "vendor_boot-chenfeng-p09b.img"
    data, layout = vb.pack(base, packed.read_bytes())
    image.write_bytes(data)
    del data
    print("Verifying final image", layout, flush=True)
    final = tmp / "from-image.ram"
    final.write_bytes(validate_layout(vb, base, image, layout))
    require(digest(final) == digest(packed), "ramdisk bytes")
    dec = tmp / "firmware.fat"
    log = run(replay, final, dec, fat)
    require("chunks=96 failures=0" in log, "UEFI replay")
    second = tmp / "tools.fat"
    ramdisk.decode(final, second, ROOT)
    require(digest(fat) == digest(dec) == digest(second), "independent decode")
    back = tmp / "readback"
    inventory(dec, back, meta["readback"])
    results = {}
    for a, t, expected in [
        ("before", "before", "NO_SLOT"), ("before", "readback", "NO_SLOT"),
        ("readback", "before", "INVALID_BUNDLE"), ("readback", "readback", "ACCEPT")
    ]:
        result = run(tmp / "gate", tmp / a / A, tmp / t / T)
        require(result == expected, (a, t, result))
        results[a + "_" + t] = result
    check_sources()
    report = dict(image=image.name, sha256=digest(image), bytes=image.stat().st_size,
                  layout=layout, packed_sha256=digest(final), fat_sha256=digest(dec),
                  payload=meta["readback"], sources={p.name:h for p,h in PINS.items()},
                  gate=meta["gate"], matrix=results, fork=meta["fork"],
                  script_sha256=digest(Path(__file__)), replay_sha256=digest(replay),
                  compressor_sha256=digest(Path(ramdisk.compressor(ROOT))),
                  chunks_verified=96, decoders=["BaseUefiDecompressLib", "TianoCompress"],
                  fsck="PASS", clusters=97526, vbmeta="preserved, signature not verified",
                  device_tested=False)
    return image, report


def main():
    require(len(sys.argv) == 1, "no arguments expected")
    os.environ["TZ"] = "UTC"
    check_sources()
    meta = json.loads(MANIFEST.read_text())
    old = json.loads(BASELINE.read_text())
    require(old["payload"] == meta["original"] and old["sha256"] == PINS[IMAGE], "P07 manifest")
    require({k for k, v in old["payload"].items() if meta["readback"][k] != v} == {A, T}, "delta")
    for key in (A, T):
        PINS[SOURCE / Path(key).name] = meta["readback"][key]
    check_sources()
    require(run("git", "-C", FORK, "rev-parse", "HEAD") == meta["fork"], "packaging revision")
    require(not run("git", "-C", FORK, "status", "--porcelain", "--", "scripts/unixnu"), "dirty tools")
    sys.path.insert(0, str(FORK / "scripts"))
    from unixnu import ramdisk, vendor_boot as vb
    last = run("bash", P8 / "check.sh").splitlines()[-1]
    require(last.startswith("PASS /"), "P08 host tests")
    with tempfile.TemporaryDirectory() as tmp:
        image, report = build(Path(tmp), Path(last[5:]), meta, old, vb, ramdisk)
        out = Path(tempfile.mkdtemp(prefix="p09b-", dir=W / "out"))
        target = out / image.name
        with target.open("xb") as dst, image.open("rb") as src:
            shutil.copyfileobj(src, dst)
        require(digest(target) == report["sha256"], "published digest")
        (out / "manifest.json").write_text(json.dumps(report, indent=2) + "\n")
        print("PASS", target, report["sha256"])


if __name__ == "__main__":
    main()
