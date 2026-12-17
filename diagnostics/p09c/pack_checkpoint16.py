"""Build the independent P0-9C stage-16 get_lockdown_mode_state pin vendor_boot (offline only).

Run from the workspace root under WSL:

    python3 -B diagnostics/p09c/pack_checkpoint16.py

Starts from the verified P0-9B candidate, uses the stage-16 kernel from private run
49924634169 (188 reviewed anchors: adds the get_lockdown_mode_state pin) and the
stage-15 ADT carrying AAPL,phandle on /arm-io/intc plus /chosen crypto-hash-method =
"sha2-384" and amfi-only-platform-code = <1>, and repeats the P0-9B
FAT/ramdisk/replay/gate/layout checks.  Never touches the original P0-9B candidate,
the original kernel.macho, stage-7..15 outputs or any device.
"""
import hashlib
import json
import os
from pathlib import Path
import shutil
import struct
import sys
import tempfile

D = Path(__file__).resolve().parent
W = D.parents[1]
sys.path.insert(0, str(D.parent / "p09a"))
from check import A, T, P8, FORK, require, run, digest, extract, compile_gate  # noqa: E402

P09A = W / "out/p09a-0hh8dkb6"
P09A_MANIFEST = P09A / "manifest.json"
P09B_DIR = W / "out/p09b-jk_wxey4"
P09B = P09B_DIR / "vendor_boot-chenfeng-p09b.img"
P09B_MANIFEST = P09B_DIR / "manifest.json"
P07 = W / "out/vendor_boot-chenfeng-p07-fat96.img"
STOCK = Path("/mnt/c/cf/restore/vendor_boot-stock.img")
NEW_KERNEL = W / "out/firstboot-p09c16-lockdown/kernel.macho"
NEW_ADT = W / "out/p09c15-fix/kernel.macho.adt"
ADT_PATCH = D / "patch_adt_aapl_phandle.py"
CHOSEN_PATCH = D / "patch_adt_chosen_crypto_hash.py"
AMFI_PATCH = D / "patch_adt_chosen_amfi_platform.py"
ROOT = Path.home() / "mu-silicium/Mu_Basecore"

OLD_KERNEL_SHA = "170b7605cc7b96889707363df0a7f98b1a9a781312a76ca6410d30596cccc8b5"
NEW_KERNEL_SHA = "3f1d7805aae342ea7d44ea08587001f46bd2d081e07b1360d27167202ca17ca8"
ADT_SHA = "e2a0a0077a9ccf2baa76cc1143cbfbd4271f2e89fc2068e82e5a90dd1ed7f9e4"
STAGE8_ADT_SHA = "5acce87a61fdace9de510c1ce30820a2a490982594d7a0a06f0cd6e211a0dce8"
STAGE11_ADT_SHA = "6548e92b3ccf63d1eb98669b31e9c7240ae59584f327fc3aafc7ce5466049ce5"
NEW_ADT_SHA = "fcbfefe4fd0ee158e9c39fb397d36cba1553f0886d59134fa69106d11d525cfa"
TRUST_SHA = "d716524c9b09ac7f90aeef97b48f36509c51b3c58ef27d289b90475e12b932d7"
TOML_SHA = "e7bb96c7e8644535f267f7900645f4599ecf47de086445ca20931bf3b18d1858"
OLD_ADT_SHA = "b1108217304cd0f68798cec5907fd0348c9b407368ca05f8450ed173393a100e"
OLD_TRUST_SHA = "80b0364868ad73891fa1b1478617aed59d781425e8397c7dd969914afc0536e4"
PATCH_SHA = "3c4f8bd1c9422743f17b3cb299d9069713fe5e6adb34cd99b16f4b53253f9546"
FIXTURE_SHA = "e7de5b48749ab9afb41d0e2e5e27fdb151cfe79deaa818e4278f80fcc576e323"

K = "EFI/UniXNU/kernel.macho"
P09A_ORIGINAL = {
    A: OLD_ADT_SHA,
    T: OLD_TRUST_SHA,
    K: OLD_KERNEL_SHA,
    "EFI/UniXNU/unixnu.toml": TOML_SHA,
}
P09B_PAYLOAD = {
    A: ADT_SHA,
    T: TRUST_SHA,
    K: OLD_KERNEL_SHA,
    "EFI/UniXNU/unixnu.toml": TOML_SHA,
}
NEW_PAYLOAD = dict(P09B_PAYLOAD, **{K: NEW_KERNEL_SHA, A: NEW_ADT_SHA})

PINS = {
    P09A_MANIFEST: "717a385cfb74d51bded58a752767cf7d5eed2b6eab1aa13fa07bb35b2b6e4038",
    P09B_MANIFEST: "000dfd87daa84bba3e5bdb703a11d1d8b6800297e3f45de870c0b097416a9c4e",
    P09B: "d3d13fe632feccaa636abf757cf17bebfbd349319d6c1e36f48b4adafe7ebf66",
    P07: "2cb62ec6708dbcdafeb48e287eff9cd077ee3ed8e7db27d4427f82eee983db11",
    STOCK: "0bf4a80a28ee09168bcc5b99d56c07d0372dd6e2a1167b55f88a4950acecfdab",
    NEW_KERNEL: NEW_KERNEL_SHA,
    NEW_ADT: NEW_ADT_SHA,
    ADT_PATCH: "c342812d55df8d26b74929228d0751d11979c30ffafc116db8acfd8b255adf43",
    CHOSEN_PATCH: "d4d38a3cc2d666a9047a6d489d86fcaa771d87fd9083c2a1759bfcb0dc217adf",
    AMFI_PATCH: "a72edb9f565bb3f71ab66439fa87f0ae9609565f9c5eeea5c8a6c0ae1742871e",
    P09A / "kernel.macho.adt": ADT_SHA,
    P09A / "kernel.macho.trustcache": TRUST_SHA,
}


def check_sources():
    for path, sha in PINS.items():
        require(digest(path) == sha, f"{path.name}: {digest(path)} != {sha}")


def check_chunks(data):
    require(struct.unpack_from("<8sQII", data) == (b"UNXNFAT1", 96 << 20, 1 << 20, 96), "geometry")
    end = 24 + 96 * 8
    for i in range(96):
        offset, length = struct.unpack_from("<II", data, 24 + 8 * i)
        require(offset == end and length >= 8 and offset + length <= len(data), f"chunk {i}")
        require(struct.unpack_from("<II", data, offset) == (length - 8, 1 << 20), f"UEFI header {i}")
        end += length
        padding = -end % 8
        require(data[end:end + padding] == bytes(padding), f"padding {i}")
        end += padding
    require(end == len(data), "packed EOF")


def inventory(fat, directory, payload):
    run("fsck.fat", "-n", fat)
    with fat.open("rb") as f:
        b = f.read(512)
    u = lambda i, n: int.from_bytes(b[i:i + n], "little")
    require(fat.stat().st_size == u(32, 4) * 512 == 96 << 20, "FAT size")
    require(u(11, 2) == 512 and b[13] == 2 and u(17, 2) == u(22, 2) == 0, "FAT32")
    require((u(32, 4) - u(14, 2) - b[16] * u(36, 4)) // 2 == 97526, "clusters")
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
    require(len(ram) < 32 << 20, "32 MiB ramdisk budget")
    require(parts["table_count"] == 1 and parts["table"][8:] == base["table"][8:]
            and struct.unpack_from("<II", parts["table"]) == (len(ram), 0), "ramdisk table")
    at = layout["vbmeta_offset"]
    require(parts["vbmeta"] and at + len(parts["vbmeta"]) <= len(data) - 64, "vbmeta range")
    require(struct.unpack_from(">QQQ", data, len(data) - 52) == (at, at, len(parts["vbmeta"])), "footer")
    require(vb.pack(base, ram)[0] == data, "repack")
    check_chunks(ram)
    return ram


def decode_ramdisk(ramdisk, data, target, work, root):
    source = work / (target.name + ".packed")
    source.write_bytes(data)
    ramdisk.decode(source, target, root)


def main():
    require(len(sys.argv) == 1, "no arguments expected")
    require(NEW_KERNEL_SHA != "PENDING", "NEW_KERNEL_SHA pin not filled")
    os.environ["TZ"] = "UTC"
    check_sources()
    meta_a = json.loads(P09A_MANIFEST.read_text())
    meta_b = json.loads(P09B_MANIFEST.read_text())
    old = json.loads((P8 / "p07.json").read_text())
    require(meta_a["original"] == P09A_ORIGINAL, "P09A original payload")
    require(meta_a["readback"] == P09B_PAYLOAD, "P09A readback payload")
    require(meta_b["payload"] == P09B_PAYLOAD, "P09B payload pins")
    require(meta_b["sha256"] == PINS[P09B], "P09B manifest image sha")
    require(meta_b["script_sha256"] == "473e6bc0f8c7c6f6c7025e3b0f330e379803aef3733b8ee1a702cee292e98347",
            "P0-9B pack.py pin")
    require(meta_b["device_tested"] is False, "P0-9B manifest device_tested")
    require(run("git", "-C", FORK, "rev-parse", "HEAD") == meta_b["fork"], "fork revision")
    require(not run("git", "-C", FORK, "status", "--porcelain", "--", "scripts/unixnu"), "dirty tools")
    sys.path.insert(0, str(FORK / "scripts"))
    from unixnu import ramdisk, vendor_boot as vb

    last = run("bash", P8 / "check.sh").splitlines()[-1]
    require(last.startswith("PASS /"), "P08 host tests")
    stage = Path(last[5:])
    work_root = Path.home() / "p09c-prep" / "tmp"
    work_root.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix="pack-", dir=work_root) as tmpname:
        tmp = Path(tmpname)
        require(compile_gate(stage, tmp) == meta_a["gate"], "60801 host gate drift")
        base = vb.parse(STOCK.read_bytes())

        # Verify and decode P0-9B, then replace only kernel.macho.
        p09b_data = P09B.read_bytes()
        parts = vb.parse(p09b_data)
        ram_old = parts["ramdisk"]
        check_chunks(ram_old)
        old_ram = tmp / "p09b.ram"
        old_ram.write_bytes(ram_old)
        fat = tmp / "working.fat"
        ramdisk.decode(old_ram, fat, ROOT)
        inventory(fat, tmp / "p09b-before", P09B_PAYLOAD)
        require(digest(fat) == meta_b["fat_sha256"], "P0-9B FAT digest")
        print("PASS P0-9B decode and payload", flush=True)

        run("mcopy", "-moi", fat, NEW_KERNEL, "::/" + K)
        run("mcopy", "-moi", fat, NEW_ADT, "::/" + A)
        inventory(fat, tmp / "staged", NEW_PAYLOAD)
        packed = tmp / "encoded.ram"
        ramdisk.encode(fat, packed, ROOT)
        image = tmp / "vendor_boot-chenfeng-p09c16-lockdown-fix.img"
        data, layout = vb.pack(base, packed.read_bytes())
        image.write_bytes(data)
        del data
        print("Verifying final image", layout, flush=True)
        final = tmp / "from-image.ram"
        final.write_bytes(validate_layout(vb, base, image, layout))
        require(digest(final) == digest(packed), "ramdisk bytes")
        dec = tmp / "firmware.fat"
        replay = stage / "host_replay"
        log = run(replay, final, dec, fat)
        require("chunks=96 failures=0" in log, "UEFI replay")
        second = tmp / "tools.fat"
        ramdisk.decode(final, second, ROOT)
        require(digest(fat) == digest(dec) == digest(second), "independent decode")
        inventory(dec, tmp / "readback", NEW_PAYLOAD)

        # P0-7 original files for the existing 4-case ADT/trustcache gate matrix.
        p07_parts = vb.parse(P07.read_bytes())
        ram_p07 = p07_parts["ramdisk"]
        check_chunks(ram_p07)
        decode_ramdisk(ramdisk, ram_p07, tmp / "before.fat", tmp, ROOT)
        inventory(tmp / "before.fat", tmp / "before", P09A_ORIGINAL)
        results = {}
        for a, t, expected in [
            ("before", "before", "NO_SLOT"), ("before", "readback", "NO_SLOT"),
            ("readback", "before", "INVALID_BUNDLE"), ("readback", "readback", "ACCEPT"),
        ]:
            result = run(tmp / "gate", tmp / a / A, tmp / t / T)
            require(result == expected, (a, t, result))
            results[a + "_" + t] = result

        # Also run the 60801 ADT/TrustCache gate with the stage-8 patched ADT.
        new_results = {}
        for a, t, expected in [
            ("staged", "before", "INVALID_BUNDLE"), ("staged", "readback", "ACCEPT"),
        ]:
            result = run(tmp / "gate", tmp / a / A, tmp / t / T)
            require(result == expected, ("stage8_" + a, t, result))
            new_results["adt_p09c8_trust_" + t] = result
        inspect = run("python3", D / "inspect_adt_interrupts.py", NEW_ADT)
        require("unresolved: 0" in inspect, "stage-8 ADT XNU parent resolution")
        print(inspect, flush=True)

        check_sources()
        report = dict(
            image=image.name, sha256=digest(image), bytes=image.stat().st_size,
            layout=layout, packed_sha256=digest(final), fat_sha256=digest(dec),
            payload=NEW_PAYLOAD, base_candidate=PINS[P09B],
            sources={
                "P09A/manifest.json": PINS[P09A_MANIFEST],
                "P09B/manifest.json": PINS[P09B_MANIFEST],
                "P09B/vendor_boot-chenfeng-p09b.img": PINS[P09B],
                "vendor_boot-chenfeng-p07-fat96.img": PINS[P07],
                "vendor_boot-stock.img": PINS[STOCK],
                "kernel.macho": NEW_KERNEL_SHA,
                "P09B/kernel.macho.adt": ADT_SHA,
                "kernel.macho.adt.stage8": STAGE8_ADT_SHA,
                "kernel.macho.adt.p09c11": STAGE11_ADT_SHA,
                "kernel.macho.adt.p09c15": NEW_ADT_SHA,
                "patch_adt_aapl_phandle.py": PINS[ADT_PATCH],
                "patch_adt_chosen_crypto_hash.py": PINS[CHOSEN_PATCH],
                "patch_adt_chosen_amfi_platform.py": PINS[AMFI_PATCH],
                "kernel.macho.trustcache": TRUST_SHA,
            },
            gate=meta_a["gate"], matrix=results, matrix_stage8_adt=new_results,
            fork=meta_b["fork"], script_sha256=digest(Path(__file__)),
            replay_sha256=digest(replay),
            compressor_sha256=digest(Path(ramdisk.compressor(ROOT))),
            chunks_verified=96, decoders=["BaseUefiDecompressLib", "TianoCompress"],
            fsck="PASS", clusters=97526, vbmeta="preserved, signature not verified",
            adt_fix=dict(
                aapl_phandle=dict(script_sha256=PINS[ADT_PATCH], input_sha256=ADT_SHA,
                                  output_sha256=STAGE8_ADT_SHA,
                                  property="AAPL,phandle = <1> on /arm-io/intc",
                                  reason="XNU AddPHandle registers interrupt parents only from AAPL,phandle; without it IODTFindInterruptParent returns NULL and IODTGetICellCounts(NULL) data-aborts"),
                chosen_crypto_hash=dict(script_sha256=PINS[CHOSEN_PATCH],
                                        input_sha256=STAGE8_ADT_SHA,
                                        output_sha256=STAGE11_ADT_SHA,
                                        old_bytes=10644, new_bytes=10692,
                                        property='crypto-hash-method = "sha2-384" on /chosen',
                                        reason="AppleImage4 reads /chosen crypto-hash-method via SecureDTGetProperty and panics with 'non-sensical crypto hash method' when absent"),
                chosen_amfi_platform=dict(script_sha256=PINS[AMFI_PATCH],
                                          input_sha256=STAGE11_ADT_SHA,
                                          output_sha256=NEW_ADT_SHA,
                                          old_bytes=10692, new_bytes=10732,
                                          property='amfi-only-platform-code = <1> on /chosen',
                                          reason="AMFI _initializeAppleMobileFileIntegrity reads /chosen amfi-only-platform-code and panics at AppleMobileFileIntegrity.cpp:5508 when absent; 4-byte value 1 keeps the strict platform-code policy"),
                old_sha256=ADT_SHA, new_sha256=NEW_ADT_SHA,
                old_bytes=10604, new_bytes=10732,
                property='AAPL,phandle = <1> on /arm-io/intc; crypto-hash-method = "sha2-384" on /chosen; amfi-only-platform-code = <1> on /chosen',
                reason="combined ADT fixes: AAPL,phandle for XNU interrupt parent lookup, /chosen crypto-hash-method for AppleImage4, and /chosen amfi-only-platform-code for AMFI init"),
            diagnostic_checkpoint=dict(patch_sha256=PATCH_SHA, private_run=49924634169,
                                       kernel_sha256=NEW_KERNEL_SHA,
                                       fixture_sha256=FIXTURE_SHA,
                                       reviewed_anchors=188,
                                       extra_pin="0xfffffff00b11e968 -> _get_lockdown_mode_state",
                                       adt_extra="amfi-only-platform-code = <1> on /chosen"),
            device_tested=False,
        )
        out = Path(tempfile.mkdtemp(prefix="p09c16-", dir=W / "out"))
        target = out / image.name
        with target.open("xb") as dst, image.open("rb") as src:
            shutil.copyfileobj(src, dst)
        require(digest(target) == report["sha256"], "published digest")
        (out / "manifest.json").write_text(json.dumps(report, indent=2) + "\n")
        print("PASS", target, report["sha256"])
        print("MANIFEST", out / "manifest.json")


if __name__ == "__main__":
    main()
