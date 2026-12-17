"""P0-9B.1 offline layout check for the verified P0-9B candidate.

Run from the workspace root under WSL:

    python3 -B diagnostics/p09b/layout_check.py

Inputs come from decoding the verified candidate image (SHA-256 d3d13fe6...) byte-for-byte;
nothing is rebuilt and no device/network is used. The host binary is compiled from the 60801
source tree produced by diagnostics/p08/check.sh: ParseKernel, AdtNode and PlaceImage are the
unedited 60801 functions (layout_host.c is only the I/O adapter).

Results distinguish "example fits under the stated descriptor assumption, runtime unverified"
from "rejected". The runtime allocation of the firmware memory map is NOT tested here.
"""
import hashlib
import json
import os
from pathlib import Path
import shutil
import struct
import subprocess
import sys
import tempfile

D = Path(__file__).resolve().parent
W = D.parents[1]
P08 = D.parent / "p08"
IOS = W / "ios27"
FORK = Path.home() / "UniXNU-fork"
MUROOT = Path.home() / "mu-silicium/Mu_Basecore"
CANDIDATE_DIR = W / "out/p09b-jk_wxey4"
IMAGE = CANDIDATE_DIR / "vendor_boot-chenfeng-p09b.img"
MANIFEST = CANDIDATE_DIR / "manifest.json"

IMAGE_SHA = "d3d13fe632feccaa636abf757cf17bebfbd349319d6c1e36f48b4adafe7ebf66"
FORK_PIN = "9e4097e4e5b88fae1b818a27cfa5014da3ae4699"
EXPECTED_PAYLOAD = {
    "EFI/UniXNU/kernel.macho":
        "170b7605cc7b96889707363df0a7f98b1a9a781312a76ca6410d30596cccc8b5",
    "EFI/UniXNU/kernel.macho.adt":
        "e2a0a0077a9ccf2baa76cc1143cbfbd4271f2e89fc2068e82e5a90dd1ed7f9e4",
    "EFI/UniXNU/kernel.macho.trustcache":
        "d716524c9b09ac7f90aeef97b48f36509c51b3c58ef27d289b90475e12b932d7",
    "EFI/UniXNU/unixnu.toml":
        "e7bb96c7e8644535f267f7900645f4599ecf47de086445ca20931bf3b18d1858",
}
KERNEL = "EFI/UniXNU/kernel.macho"
ADT = "EFI/UniXNU/kernel.macho.adt"
TRUST = "EFI/UniXNU/kernel.macho.trustcache"
TOML = "EFI/UniXNU/unixnu.toml"

MiB = 1 << 20
BLOCK = 2 << 20
DEFAULT_WINDOW = 256 << 20
EXPECTED_ARGS = 0x8C595C000
EXPECTED_TREE = 0x8C595D000
EXPECTED_TRUST = 0x8C5960000
EXPECTED_USED = 0x5974000
EXPECTED_TOP = 0x8C5978000
EXPECTED_ADDRESS = 0x8C0004000


def require(ok, label):
    if not ok:
        raise ValueError(label)


def digest(path):
    with Path(path).open("rb") as f:
        return hashlib.file_digest(f, "sha256").hexdigest()


def digest_bytes(data):
    return hashlib.sha256(data).hexdigest()


def run(*args, timeout=600, env=None):
    cmd = [str(a) for a in args]
    done = subprocess.run(cmd, stdout=subprocess.PIPE, stderr=subprocess.PIPE,
                          text=True, timeout=timeout, env=env)
    if done.returncode != 0:
        raise RuntimeError(f"{' '.join(cmd)} failed ({done.returncode}): "
                           f"{(done.stderr or done.stdout)[-1500:]}")
    return done.stdout


def run_capture(*args, timeout=120, env=None):
    cmd = [str(a) for a in args]
    done = subprocess.run(cmd, stdout=subprocess.PIPE, stderr=subprocess.PIPE,
                          text=True, timeout=timeout, env=env)
    return done.returncode, done.stdout, done.stderr


# --------------------------------------------------------------------------- candidate readback
def check_payload_hashes(hashes, expected):
    if set(hashes) != set(expected):
        raise ValueError("payload file set differs from the verified manifest")
    for name, want in expected.items():
        if hashes[name] != want:
            raise ValueError(f"payload digest mismatch: {name}")


def decode_candidate(tmp, manifest):
    require(IMAGE.is_file(), f"missing candidate image: {IMAGE}")
    data = IMAGE.read_bytes()
    require(len(data) == 100663296, "candidate image size")
    require(digest_bytes(data) == IMAGE_SHA == manifest.get("sha256"), "candidate image digest")
    require(manifest.get("image") == IMAGE.name, "manifest image name")
    require(manifest.get("payload") == EXPECTED_PAYLOAD, "manifest payload pins")
    require(manifest.get("fork") == FORK_PIN, "manifest fork pin")
    require(run("git", "-C", FORK, "rev-parse", "HEAD").strip() == FORK_PIN, "fork revision")
    require(not run("git", "-C", FORK, "status", "--porcelain", "--", "scripts/unixnu"),
            "dirty fork scripts/unixnu")
    require(MUROOT.is_dir(), f"missing Mu Basecore: {MUROOT}")

    sys.path.insert(0, str(FORK / "scripts"))
    from unixnu import ramdisk, vendor_boot

    parts = vendor_boot.parse(data)
    raw = tmp / "candidate.ram"
    raw.write_bytes(parts["ramdisk"])
    fat = tmp / "candidate.fat"
    ramdisk.decode(raw, fat, MUROOT)
    run("fsck.fat", "-n", fat)
    out = tmp / "decoded"
    out.mkdir()
    run("mcopy", "-si", fat, "::/EFI", out)
    files = {p.relative_to(out).as_posix(): p for p in sorted(out.rglob("*")) if p.is_file()}
    hashes = {name: digest(path) for name, path in files.items()}
    check_payload_hashes(hashes, EXPECTED_PAYLOAD)
    return files, hashes, {
        "packed_bytes": len(parts["ramdisk"]),
        "packed_sha256": digest_bytes(parts["ramdisk"]),
        "fat_sha256": digest(fat),
    }


# --------------------------------------------------------------------------- 60801 host
def build_host(tmp, manifest):
    out = run("bash", P08 / "check.sh")
    lines = out.strip().splitlines()
    require(lines and lines[-1].startswith("PASS /"), "P0-8 host check did not pass")
    stage = Path(lines[-1][5:])
    driver = stage / "drivers/DarwinBoot/DarwinBootPkg/Driver"
    require(digest(driver / "DarwinBoot.c") == manifest["gate"]["DarwinBoot.c"],
            "60801 DarwinBoot.c drift")
    require(digest(driver / "WindowSize.h") == manifest["gate"]["WindowSize.h"],
            "60801 WindowSize.h drift")
    src = (driver / "DarwinBoot.c").read_text()

    def cut(first, last):
        require(src.count(first) == 1, f"marker not unique: {first!r}")
        begin = src.index(first)
        end = src.find(last, begin + len(first))
        require(end > begin, f"closing marker missing for {first!r}")
        return src[begin:end]

    def define(path, name):
        hits = [line for line in path.read_text().splitlines()
                if line.startswith("#define " + name + " ")]
        require(len(hits) == 1, f"define {name} in {path.name}")
        return hits[0]

    reserve = [line for line in (driver / "MemoryWindow.h").read_text().splitlines()
               if line.startswith("#define DARWIN_WINDOW_RESERVE(Size)")]
    require(len(reserve) == 1, "DARWIN_WINDOW_RESERVE definition")
    pieces = [
        define(driver / "ChenfengMap.h", "CF_MAP_BYTES"),
        define(driver / "LoaderInputs.h", "DARWIN_INPUT_COUNT"),
        define(driver / "LoaderInputs.h", "DARWIN_INPUT_RECORD_SIZE"),
        reserve[0],
        cut("#define WINDOW_SIZE", "STATIC EFI_HANDLE"),
        cut("STATIC UINT32 U32", "STATIC\nEFI_STATUS\nReadBootVideo"),
        cut("STATIC\nEFI_STATUS\nParseKernelHeader", "STATIC\nBOOLEAN\nAdtNode ("),
        cut("STATIC\nBOOLEAN\nAdtNode (", "STATIC\nBOOLEAN\nValidTrustCaches"),
        cut("STATIC\nVOID\nPlaceImage", "// The table for free memory outside"),
    ]
    inc = tmp / "layout.inc"
    inc.write_text("\n".join(pieces) + "\n")
    exe = tmp / "layout_host"
    compile_cmd = [
        "gcc", "-std=c11", "-O1", "-g", "-Wall", "-Wextra", "-Werror", "-Wno-unused-function",
        "-fsanitize=undefined,bounds", "-fno-sanitize-recover=all",
        "-I", driver, "-I", tmp, D / "layout_host.c", "-o", exe,
    ]
    done = subprocess.run([str(a) for a in compile_cmd], stdout=subprocess.PIPE,
                          stderr=subprocess.PIPE, text=True)
    require(done.returncode == 0, f"layout_host compile failed: {done.stderr[-2000:]}")
    return exe, {
        "stage": str(stage),
        "driver_DarwinBoot.c": digest(driver / "DarwinBoot.c"),
        "driver_WindowSize.h": digest(driver / "WindowSize.h"),
        "driver_MemoryWindow.h": digest(driver / "MemoryWindow.h"),
        "layout.inc": digest(inc),
        "layout_host.c": digest(D / "layout_host.c"),
        "layout_host": digest(exe),
    }, inc


def parse_host(text):
    out = {}
    for line in text.splitlines():
        if "=" in line:
            key, value = line.split("=", 1)
            out[key] = value
    return out


def run_host(exe, kernel_path, adt_path, desc_start, tc_size, ramdisk=0, addon=0, policy=0):
    code, out, err = run_capture(exe, kernel_path, adt_path, hex(desc_start),
                                 ramdisk, tc_size, addon, policy, timeout=60)
    require(code == 0, f"layout_host exited {code}: {err[-500:]}")
    host = parse_host(out)
    require("status" in host, f"unparseable layout_host output: {out!r}")
    return host


# --------------------------------------------------------------------------- ADT variants
def parse_adt(data):
    def node(pos):
        if pos + 8 > len(data):
            raise ValueError("truncated ADT node")
        count, children = struct.unpack_from("<II", data, pos)
        pos += 8
        props = []
        for _ in range(count):
            if pos + 36 > len(data):
                raise ValueError("truncated ADT property")
            raw, length = struct.unpack_from("<32sI", data, pos)
            pos += 36
            if pos + length > len(data):
                raise ValueError("truncated ADT property value")
            name = raw.split(b"\0", 1)[0].decode("ascii")
            props.append((name, data[pos:pos + length]))
            pos += (length + 3) & ~3
            if pos > len(data):
                raise ValueError("truncated ADT padding")
        kids = []
        for _ in range(children):
            child, pos = node(pos)
            kids.append(child)
        return {"props": props, "children": kids}, pos

    root, end = node(0)
    if end != len(data):
        raise ValueError("ADT trailing bytes")
    return root


def serialize_adt(root):
    out = bytearray()

    def emit(item):
        out.extend(struct.pack("<II", len(item["props"]), len(item["children"])))
        for name, value in item["props"]:
            raw = name.encode("ascii")
            if not raw or len(raw) > 31 or b"\0" in raw:
                raise ValueError(f"bad property name {name!r}")
            out.extend(struct.pack("<32sI", raw, len(value)))
            out.extend(value)
            out.extend(bytes((-len(value)) % 4))
        for child in item["children"]:
            emit(child)

    emit(root)
    return bytes(out)


def chosen_props(data):
    root = parse_adt(data)
    for child in root["children"]:
        props = {name: value for name, value in child["props"]}
        if props.get("name", b"").rstrip(b"\0") == b"chosen":
            return {name: value for name, value in child["props"] if name != "name"}
    raise ValueError("ADT has no /chosen node")


def memory_map_props(data):
    root = parse_adt(data)

    def find(item, path, depth):
        props = {name: value for name, value in item["props"]}
        name = props.get("name", b"").rstrip(b"\0").decode("ascii", "replace")
        full = path + "/" + name if depth else ""
        if full == "/chosen/memory-map":
            return props
        for child in item["children"]:
            found = find(child, full, depth + 1)
            if found is not None:
                return found
        return None

    found = find(root, "", 0)
    if found is None:
        raise ValueError("ADT has no /chosen/memory-map node")
    return found


def adt_variant(data, extra_props):
    root = parse_adt(data)
    require(serialize_adt(root) == data, "ADT parser round trip")
    for child in root["children"]:
        props = {name: value for name, value in child["props"]}
        if props.get("name", b"").rstrip(b"\0") == b"chosen":
            names = {name for name, _ in child["props"]}
            for name, value in extra_props:
                require(name not in names, f"duplicate variant property {name}")
                child["props"].append((name, value))
            return serialize_adt(root)
    raise ValueError("ADT has no /chosen node")


# --------------------------------------------------------------------------- layout evaluation
def evaluate(host, desc_start, desc_end, dram_base, dram_size, reservations):
    """Apply the offline gate around the 60801 PlaceImage result.

    The descriptor is the historical MR3 single descriptor or a synthetic test assumption; this
    function never claims the runtime firmware memory map looks like it.
    """
    if host.get("status") != "ok":
        return {"verdict": "rejected", "reason": host.get("reason", "host_rejected")}
    address = int(host["address"], 0)
    window = int(host["window_size"], 0)
    used = int(host["used"], 0)
    head = int(host["head_size"], 0)
    excluded = host.get("excluded") == "1"

    def reject(reason, **extra):
        return {"verdict": "rejected", "reason": reason, **extra}

    if desc_end <= desc_start:
        return reject("no_descriptor")
    dram_end = dram_base + dram_size
    if address < dram_base or address + window > dram_end:
        return reject("dram_range_exceeded",
                      address=address, window_end=address + window, dram_end=dram_end,
                      excess=max(0, address + window - dram_end))
    if address < desc_start or address + window > desc_end:
        return reject("descriptor_too_small",
                      address=address, window_end=address + window,
                      descriptor=[desc_start, desc_end])
    if excluded and (head > window or address + head > desc_end):
        return reject("head_too_large", head_size=head, window=window)
    for start, end in reservations:
        if end > start and address < end and start < address + window:
            return reject("reserved_overlap", reservation=[hex(start), hex(end)],
                          address=address, window_end=address + window)
    if used > window - BLOCK:
        return reject("used_exceeds_window", used=used, window=window)
    return {
        "verdict": "example_fits_runtime_unverified",
        "runtime_verified": False,
        "address": address,
        "window_size": window,
        "window_end": address + window,
        "used": used,
        "head_size": head,
        "dram_end": dram_end,
        "descriptor": [desc_start, desc_end],
        # Spare space under the stated assumptions (not a claim about the runtime map).
        "window_tail_reserved": BLOCK,
        "window_usable_limit": window - BLOCK,
        "spare_after_used": window - BLOCK - used,
        "dram_margin_after_window": dram_end - (address + window),
        "descriptor_slack": desc_end - (address + window),
        "head_spare": (window - head) if excluded else None,
    }


def observed(host):
    if host.get("status") != "ok":
        return {"status": "rejected", "reason": host.get("reason")}
    keys = ["explicit_window", "excluded", "keep_packed", "has_ramdisk", "has_trustcache",
            "has_addon", "has_policy", "segments", "kernel_base", "kernel_end", "kernel_entry",
            "window_size", "window_end", "descriptor_aligned_start", "block_offset", "address",
            "args", "tree", "ramdisk", "trustcache", "addon", "policy", "used", "head_size",
            "top_of_kernel_data"]
    return {"status": "ok", **{key: int(host[key], 0) for key in keys}}


def main():
    require(len(sys.argv) == 1, "no arguments expected")
    os.environ["TZ"] = "UTC"
    require(IMAGE.is_file() and MANIFEST.is_file(), f"missing verified candidate in {CANDIDATE_DIR}")
    manifest = json.loads(MANIFEST.read_text())

    # MR3 capture values are the historical descriptor assumption; check_mr3 also pins its inputs.
    sys.path.insert(0, str(IOS))
    from check_mr3 import measure_mr3
    mr3 = measure_mr3()
    desc_start = int(mr3["descriptor_start"], 16)
    desc_end = int(mr3["descriptor_end_exclusive"], 16)
    first_res = int(mr3["first_android_reservation"], 16)
    require((desc_start, desc_end) == (0x8C0000000, 0xB00000000), "MR3 descriptor changed")
    mr3_reservations = [(first_res, first_res + 1)]

    with tempfile.TemporaryDirectory() as temp:
        tmp = Path(temp)
        files, payload_hashes, decode_info = decode_candidate(tmp, manifest)
        exe, host_info, inc = build_host(tmp, manifest)

        adt_bytes = files[ADT].read_bytes()
        kernel_path = files[KERNEL]
        trust_size = files[TRUST].stat().st_size
        require(trust_size == 91736, "trustcache size")

        base_chosen = chosen_props(adt_bytes)
        memory_map = memory_map_props(adt_bytes)
        dram_base = int.from_bytes(base_chosen["dram-base"], "little")
        dram_size = int.from_bytes(base_chosen["dram-size"], "little")
        require((dram_base, dram_size) == (0x8C0000000, 0x200000000), "candidate DRAM range")
        require("darwinboot-memory-size" not in base_chosen and
                "darwinboot-memory-excluded" not in base_chosen, "candidate ADT window fields")
        require("TrustCache" in memory_map and len(memory_map["TrustCache"]) == 16,
                "candidate TrustCache slot")

        variants = {
            "explicit_256m": [("darwinboot-memory-size", struct.pack("<Q", 256 << 20))],
            "explicit_512m": [("darwinboot-memory-size", struct.pack("<Q", 512 << 20))],
            "excluded_512m": [("darwinboot-memory-size", struct.pack("<Q", 512 << 20)),
                              ("darwinboot-memory-excluded", bytes(16))],
            "explicit_8gib": [("darwinboot-memory-size", struct.pack("<Q", 8 << 30))],
            "explicit_16gib": [("darwinboot-memory-size", struct.pack("<Q", 16 << 30))],
            "explicit_128mib_invalid": [("darwinboot-memory-size", struct.pack("<Q", 128 << 20))],
            "explicit_unaligned_invalid": [("darwinboot-memory-size", struct.pack("<Q", 0x10001000))],
        }
        variant_paths = {}
        variant_info = {}
        for name, props in variants.items():
            data = adt_variant(adt_bytes, props)
            path = tmp / f"adt-{name}.bin"
            path.write_bytes(data)
            variant_paths[name] = path
            parsed = chosen_props(data)
            require(parsed.get("dram-base") == base_chosen["dram-base"] and
                    parsed.get("dram-size") == base_chosen["dram-size"], f"variant {name} DRAM")
            variant_info[name] = {"sha256": digest(path), "bytes": len(data),
                                  "properties": [k for k, _ in props]}

        cases = []

        def case(name, adt_path, c_desc_start, c_desc_end, expected_verdict, expected_reason=None,
                 tc_size=None, ramdisk=0, addon=0, policy=0, reservations=None, extra=None):
            host = run_host(exe, kernel_path, adt_path, c_desc_start,
                            trust_size if tc_size is None else tc_size,
                            ramdisk=ramdisk, addon=addon, policy=policy)
            chosen = mr3_reservations if reservations is None else reservations
            ev = evaluate(host, c_desc_start, c_desc_end, dram_base, dram_size, chosen)
            require(ev["verdict"] == expected_verdict,
                    f"{name}: predicted {expected_verdict}, got {ev}")
            if expected_reason is not None:
                require(ev.get("reason") == expected_reason,
                        f"{name}: expected reason {expected_reason}, got {ev}")
            if extra is not None:
                extra(host, ev)
            cases.append({
                "name": name,
                "expected": {"verdict": expected_verdict, "reason": expected_reason},
                "verdict": ev["verdict"],
                "reason": ev.get("reason"),
                "runtime_verified": False,
                "label": ("示例可放下，运行时待证" if ev["verdict"] == "example_fits_runtime_unverified"
                          else "已拒绝"),
                "descriptor_assumption": {"start": hex(c_desc_start), "end": hex(c_desc_end)},
                "reservations": [[hex(a), hex(b)] for a, b in chosen],
                "offsets": {"ramdisk_bytes": ramdisk, "trustcache_bytes": trust_size,
                            "addon_bytes": addon, "policy_bytes": policy},
                "observed": observed(host),
                "gate": {k: (hex(v) if isinstance(v, int) and k in
                             ("address", "window_size", "window_end", "used", "head_size",
                              "dram_end", "excess", "window_tail_reserved", "window_usable_limit",
                              "spare_after_used", "dram_margin_after_window", "descriptor_slack",
                              "head_spare", "reservation_start", "reservation_end") else v)
                         for k, v in ev.items()},
            })

        def fields(**wanted):
            def check(host, ev):
                for key, want in wanted.items():
                    require(ev["verdict"] == "example_fits_runtime_unverified", f"not accepted {ev}")
                    got = int(host[key], 0)
                    require(got == want, f"{key}: expected {hex(want)}, got {hex(got)}")
            return check

        # Positive examples: only "fits under the stated descriptor assumption".
        case("candidate_default_256m", files[ADT], desc_start, desc_end,
             "example_fits_runtime_unverified", extra=fields(
                 explicit_window=0, excluded=0, keep_packed=0, has_trustcache=1,
                 segments=10, window_size=DEFAULT_WINDOW, address=EXPECTED_ADDRESS,
                 window_end=0x8D0004000, args=EXPECTED_ARGS, tree=EXPECTED_TREE,
                 trustcache=EXPECTED_TRUST, used=EXPECTED_USED,
                 top_of_kernel_data=EXPECTED_TOP, head_size=0))
        case("candidate_explicit_256m", variant_paths["explicit_256m"], desc_start, desc_end,
             "example_fits_runtime_unverified", extra=fields(
                 explicit_window=1, excluded=0, window_size=256 << 20,
                 window_end=0x8D0004000, address=EXPECTED_ADDRESS, used=EXPECTED_USED))
        case("candidate_explicit_512m", variant_paths["explicit_512m"], desc_start, desc_end,
             "example_fits_runtime_unverified", extra=fields(
                 explicit_window=1, excluded=0, window_size=512 << 20,
                 window_end=0x8E0004000, address=EXPECTED_ADDRESS, used=EXPECTED_USED))
        excluded_head = EXPECTED_USED + (32 << 20)
        case("candidate_excluded_512m", variant_paths["excluded_512m"], desc_start, desc_end,
             "example_fits_runtime_unverified", extra=fields(
                 explicit_window=1, excluded=1, window_size=512 << 20,
                 window_end=0x8E0004000, address=EXPECTED_ADDRESS, used=EXPECTED_USED,
                 head_size=excluded_head))

        # Negative cases: every one must be rejected for the stated reason.
        def old_8gib(host, ev):
            require(ev.get("excess") == 0x4000, f"old model excess: {ev}")
            require(int(host["address"], 0) == EXPECTED_ADDRESS, "old model address")
            require(int(host["window_size"], 0) == (8 << 30), "old model window")
            require(int(host["used"], 0) == EXPECTED_USED, "old model used")

        case("counterexample_old_8gib_model", variant_paths["explicit_8gib"], desc_start, desc_end,
             "rejected", "dram_range_exceeded", extra=old_8gib)
        case("explicit_128mib_below_parser_minimum", variant_paths["explicit_128mib_invalid"],
             desc_start, desc_end, "rejected", "adt_parse")
        case("explicit_window_unaligned", variant_paths["explicit_unaligned_invalid"],
             desc_start, desc_end, "rejected", "adt_parse")
        case("explicit_16gib_beyond_dram", variant_paths["explicit_16gib"], desc_start, desc_end,
             "rejected", "dram_range_exceeded")

        overlap_desc_start = 0x8CC000000
        simulated_reservations = [(0x8D0000000, 0x8D0010000)]

        def overlap_check(host, ev):
            require(ev.get("reservation") == ["0x8d0000000", "0x8d0010000"], f"overlap detail {ev}")
            require(ev["verdict"] == "rejected" and ev.get("reason") == "reserved_overlap",
                    f"overlap not rejected: {ev}")

        case("reserved_overlap_simulated", files[ADT], overlap_desc_start, desc_end,
             "rejected", "reserved_overlap", reservations=simulated_reservations,
             extra=overlap_check)
        case("descriptor_too_small", files[ADT], desc_start, 0x8C8000000,
             "rejected", "descriptor_too_small")
        case("no_descriptor", files[ADT], desc_start, desc_start,
             "rejected", "no_descriptor")
        case("addon_too_large", files[ADT], desc_start, desc_end,
             "rejected", "used_exceeds_window", addon=0xFE00000)
        case("policy_size_overflow", files[ADT], desc_start, desc_end,
             "rejected", "overflow", policy=0xFFFFFFFFFFFFF000)
        case("descriptor_start_overflow", files[ADT], 0xFFFFFFFFFFFFF000, desc_end,
             "rejected", "overflow")

        # Input mismatch checks: a wrong digest for any of the four files must be rejected.
        mismatch_cases = []
        for name in sorted(EXPECTED_PAYLOAD):
            wrong = dict(payload_hashes)
            wrong[name] = ("0" if wrong[name][0] != "0" else "1") + wrong[name][1:]
            rejected = False
            try:
                check_payload_hashes(wrong, EXPECTED_PAYLOAD)
            except ValueError as error:
                rejected = "digest mismatch" in str(error)
            require(rejected, f"mismatch not rejected: {name}")
            mismatch_cases.append({"file": name, "expected": "digest_mismatch",
                                   "verdict": "rejected", "rejected": rejected})
        require(set(payload_hashes) == set(EXPECTED_PAYLOAD), "payload file set")

        summary = {
            "examples_fit": sum(1 for c in cases
                                if c["verdict"] == "example_fits_runtime_unverified"),
            "rejected": sum(1 for c in cases if c["verdict"] == "rejected"),
            "mismatch_rejected": len(mismatch_cases),
            "all_cases_passed": True,
            "runtime_verified": False,
            "device_tested": False,
            "verdict": "OFFLINE_EXAMPLE_FITS_RUNTIME_UNVERIFIED",
            "note": "示例仅在给定 MR3/合成描述符假设下可由 60801 PlaceImage 放入；"
                    "真实固件 AllocateWindow/AllocateSpan 的位置、保留区与 XNU 内存字段未实测。",
        }
        report = {
            "schema": "p09b-layout-v1",
            "script": "diagnostics/p09b/layout_check.py",
            "script_sha256": digest(Path(__file__)),
            "layout_host_sha256": digest(D / "layout_host.c"),
            "candidate": {
                "directory": str(CANDIDATE_DIR.relative_to(W)),
                "image": IMAGE.name,
                "image_sha256": IMAGE_SHA,
                "image_bytes": 100663296,
                "manifest_sha256": digest(MANIFEST),
                "decode": decode_info,
                "payload": payload_hashes,
            },
            "host": host_info,
            "adt": {
                "sha256": digest_bytes(adt_bytes),
                "bytes": len(adt_bytes),
                "dram_base": hex(dram_base),
                "dram_size": hex(dram_size),
                "dram_end": hex(dram_base + dram_size),
                "darwinboot_memory_size_present": False,
                "darwinboot_memory_excluded_present": False,
                "memory_map_properties": sorted(k for k in memory_map if k != "name"),
                "trustcache_slot_value_hex": memory_map["TrustCache"].hex(),
                "variants": variant_info,
            },
            "field_sources": {
                "kernel": "candidate FAT 回读 EFI/UniXNU/kernel.macho（SHA-256 固定）",
                "adt": "candidate FAT 回读 EFI/UniXNU/kernel.macho.adt（SHA-256 固定）",
                "window_size": "60801 DarwinBoot.c AdtNode 读取 /chosen/darwinboot-memory-size；"
                               "缺省时为 WINDOW_SIZE=SIZE_256MB；显式值经 DarwinWindowSizeValid 检查",
                "address": "60801 AllocateWindow 候选公式：align_up(descriptor_start, 2MiB) + "
                           "(Kernel.Base & (2MiB-1))；描述符起点取 MR3 记录或测试假设",
                "layout": "60801 PlaceImage（Address, Kernel, TreeSize=len(ADT), RamdiskBytes=0, "
                          "TrustCacheSize=91736, AddonSize, PolicySize）",
                "reserve_head": "60801 MemoryWindow.h DARWIN_WINDOW_RESERVE（仅 explicit+excluded 模式）",
                "descriptor": "MR3 手抄屏幕单条 type-7 描述符 [0x8c0000000,0xb00000000) 及 "
                              "first_android_reservation=0xaeef00000；真实 UEFI 内存图未取得",
            },
            "descriptor_assumptions": {
                "mr3": {
                    "descriptor_start": mr3["descriptor_start"],
                    "descriptor_end_exclusive": mr3["descriptor_end_exclusive"],
                    "first_android_reservation": hex(first_res),
                    "source": "ios27/check_mr3.py measure_mr3()（历史拍屏转录，非运行时内存图）",
                },
                "note": "正例的 window/address 仅表示在该描述符起点假设下 PlaceImage 数学上可放入；"
                        "不证明固件真的会分配该区间，也不证明该区间在最终 EFI 图中为空闲。",
            },
            "cases": cases,
            "mismatch_cases": mismatch_cases,
            "summary": summary,
            "limit": "未执行固件 AllocateWindow/AllocateSpan、未读取真实 UEFI 内存图、未进入 XNU；"
                     "不修改/重打包任何镜像。",
        }

        out = Path(tempfile.mkdtemp(prefix="p09b-layout-", dir=W / "out"))
        for name, path in variant_paths.items():
            shutil.copyfile(path, out / f"adt-{name}.bin")
        shutil.copyfile(inc, out / "layout.inc")
        (out / "report.json").write_text(json.dumps(report, indent=2) + "\n")
        print("PASS", out)
        print("cases:", len(cases), "examples_fit:", summary["examples_fit"],
              "rejected:", summary["rejected"], "mismatch_rejected:", summary["mismatch_rejected"])
        print("candidate layout: address=%s window=%s end=%s used=%s top=%s" % (
            hex(EXPECTED_ADDRESS), hex(DEFAULT_WINDOW), hex(0x8D0004000),
            hex(EXPECTED_USED), hex(EXPECTED_TOP)))


if __name__ == "__main__":
    main()
