"""P0-9A offline fixture and 60801 compatibility checks. Run under WSL."""
import hashlib
import json
from pathlib import Path
import shutil
import struct
import subprocess as sp
import sys
import tempfile

D = Path(__file__).resolve().parent
W = D.parents[1]
P8 = D.parent / "p08"
FORK = Path.home() / "UniXNU-fork"
BUNDLER = Path.home() / "UniXNU/scripts/bundle-ipsw-trust.py"
INPUT = W / "ios27/inputs/24A446/d93ap"
IMAGE = W / "out/vendor_boot-chenfeng-p07-fat96.img"
MU = W / "out/Mu-chenfeng-p08-keys.img"
HW = W / "out/firstboot/hardware.dtb"
K = "EFI/UniXNU/kernel.macho"
A, T = K + ".adt", K + ".trustcache"
TC_HASH = "d716524c9b09ac7f90aeef97b48f36509c51b3c58ef27d289b90475e12b932d7"


def require(ok, label):
    if not ok:
        raise ValueError(label)


def digest(path):
    with path.open("rb") as f:
        return hashlib.file_digest(f, "sha256").hexdigest()


def run(*args):
    return sp.run(args, check=True, stdout=sp.PIPE, text=True, timeout=180).stdout.strip()


def compile_gate(stage, tmp):
    driver = stage / "drivers/DarwinBoot/DarwinBootPkg/Driver"
    src = (driver / "DarwinBoot.c").read_text()
    defines = []
    for header, key in [("ChenfengMap.h", "CF_MAP_BYTES"),
                        ("LoaderInputs.h", "DARWIN_INPUT_COUNT"),
                        ("LoaderInputs.h", "DARWIN_INPUT_RECORD_SIZE")]:
        line, = [s for s in (driver / header).read_text().splitlines()
                 if s.startswith("#define " + key + " ")]
        defines.append(line)
    start = src.index("STATIC\nBOOLEAN\nAdtNode (")
    end = src.index("\n}", src.index("ValidTrustCaches (CONST", start)) + 2
    (tmp / "parser.inc").write_text("\n".join(defines) + "\n" + src[start:end] + "\n")
    start = src.index("  if (TrustCaches != NULL) {", src.index("P8 13 READ TRUSTCACHE"))
    end = src.index("\n  }", src.index("else if (TrustCacheOffset != MAX_UINTN)", start)) + 4
    (tmp / "pair.inc").write_text(src[start:end] + "\n")
    run("gcc", "-std=c11", "-Wall", "-Wextra", "-Werror", "-O1",
        "-fsanitize=undefined,bounds", "-fno-sanitize-recover=all",
        "-I", driver, "-I", tmp, D / "gate.c", "-o", tmp / "gate")
    return {f.name: digest(f) for f in [driver / "DarwinBoot.c", driver / "WindowSize.h",
            tmp / "parser.inc", tmp / "pair.inc", D / "gate.c", D / "check.py"]}


def normalize(data, with_slot):
    # Compare all serialized bytes except the random seed and one added property.
    pos = 0
    slots, seeds = [], []
    out = bytearray(data)

    def walk(parent, depth):
        nonlocal pos
        require(depth <= 64, "depth")
        node = pos
        count, children = struct.unpack_from("<II", data, pos)
        pos += 8
        fields = {}
        for _ in range(count):
            name, size = struct.unpack_from("<32sI", data, pos)
            name = name.split(b"\0")[0]
            pos += 36
            require(name not in fields and pos + size <= len(data), "property")
            fields[name] = (pos, size)
            pos += (size + 3) & ~3
        p, n = fields[b"name"]
        path = parent + (data[p:p+n].rstrip(b"\0"),) if depth else ()
        if path == (b"chosen",):
            p, n = fields[b"random-seed"]
            require(n == 256, "seed length")
            seeds.append(p)
            out[p:p+n] = bytes(n)
        if b"TrustCache" in fields:
            p, n = fields[b"TrustCache"]
            require(path == (b"chosen", b"memory-map") and n == 16
                    and data[p:p+n] == bytes(16), "TrustCache placement")
            slots.append(p)
            struct.pack_into("<I", out, node, count-1)
        for _ in range(children):
            walk(path, depth+1)

    walk((), 0)
    require(pos == len(data) and len(seeds) == 1 and len(slots) == int(with_slot), "ADT layout")
    if slots:
        p = slots[0]
        del out[p-36:p+16]
    return out, slots[0] if slots else None


def extract(fat, dest):
    dest.mkdir()
    run("mcopy", "-si", fat, "::/EFI", dest)
    return {str(f.relative_to(dest)): digest(f) for f in dest.rglob("*") if f.is_file()}


def verify(tmp, stage, report):
    meta = json.loads((P8 / "p07.json").read_text())
    source = json.loads((INPUT / "inputs.json").read_text())
    pins = {
        IMAGE: "2cb62ec6708dbcdafeb48e287eff9cd077ee3ed8e7db27d4427f82eee983db11",
        MU: "fa1cea749bc8cd3ac772b47aac70d32587bd8be54f24ec9330c2a4706ba953a0",
        HW: "60e73441bd8d06827ce4561bee9f4d76c38fb0d17ebe23728a76f2a76a0b4af1",
        BUNDLER: "e45464ce5b98c4f7cb66dc3ce7f86aac2c479f2dab6bb403619519d81ee71bb5",
        INPUT / "StaticTrustCache": source["StaticTrustCache"]["sha256"],
        INPUT / "KernelCache": source["KernelCache"]["sha256"],
        W / "out/firstboot/kernel.macho": meta["payload"][K],
        W / "out/firstboot/ramdisk2.img": meta["inputs"]["ramdisk2.img"],
        W / "out/firstboot/kernel.macho.adt": meta["payload"][A],
    }

    def check_pins():
        for path, expected in pins.items():
            require(digest(path) == expected, path.name)

    check_pins()
    report["inputs"] = {p.name: h for p, h in pins.items()}
    report["gate"] = compile_gate(stage, tmp)
    fat = tmp / "workspace.fat"
    raw = tmp / "original.ram"
    with IMAGE.open("rb") as f:
        header = f.read(28)
        page, size = struct.unpack_from("<I8xI", header, 12)
        f.seek(page)
        raw.write_bytes(f.read(size))
    require(digest(raw) == meta["packed_sha"], "packed")
    run(stage / "host_replay", raw, fat)
    require(digest(fat) == meta["fat_sha"], "FAT")
    old = tmp / "old"
    require(extract(fat, old) == meta["payload"], "P07 payload")
    require((old / T).read_bytes() == (INPUT / "StaticTrustCache").read_bytes(), "source")
    report["original"] = meta["payload"]
    new = tmp / "new"
    (new / A).parent.mkdir(parents=True)
    run(sys.executable, "-B", BUNDLER, new / T, INPUT / "StaticTrustCache")
    require(digest(new / T) == TC_HASH, "unexpected bundle")
    tc = (new / T).read_bytes()
    require(struct.unpack_from("<III", tc) == (1, 8, 2)
            and struct.unpack_from("<I", tc, 28)[0] == 3821
            and tc[8:] == (old / T).read_bytes()[25:], "24A446 module drift")
    report["module"] = {"version": 2, "entries": 3821, "bytes": len(tc)-8,
                        "intact": True, "bundle_bytes": len(tc)}
    report["fork"] = run("git", "-C", FORK, "rev-parse", "HEAD")
    require(report["fork"] == "9e4097e4e5b88fae1b818a27cfa5014da3ae4699", "fork revision")
    require(not run("git", "-C", FORK, "status", "--porcelain", "--", "scripts/unixnu"), "dirty generator")
    sys.path.insert(0, str(FORK / "scripts"))
    from unixnu import devicetree as dt
    from unixnu.cli import parser
    from unixnu.config import Context
    device = W / "device-repos/UniXNU-chenfeng27"
    ctx = Context(parser().parse_args(["status", "-D", str(device), "--out", str(tmp),
                                      "--os", "ios-27.0.1-24A446"]))
    report["board_sha256"] = digest(device / "board.toml")
    adt = dt.generate(HW, ctx.board, trust=True)
    base, _ = normalize((old / A).read_bytes(), False)
    candidate, slot = normalize(adt, True)
    require(base == candidate, "ADT changed outside seed and TrustCache")
    (new / A).write_bytes(adt)
    report["adt"] = {"old_bytes": len(base), "bytes": len(adt), "slot": slot,
                     "normalized_sha256": hashlib.sha256(base).hexdigest()}

    tests = report["tests"] = {}

    def case(name, tree, file, expected):
        result = run(tmp / "gate", tree, file)
        print(name, result, flush=True)
        require(result == expected, (name, expected, result))
        tests[name] = result

    case("old_old", old / A, old / T, "NO_SLOT")
    case("old_new", old / A, new / T, "NO_SLOT")
    case("new_old", new / A, old / T, "INVALID_BUNDLE")
    case("new_new", new / A, new / T, "ACCEPT")
    bad = tmp / "invalid.adt"
    for i in (0, 8):
        changed = bytearray(adt)
        changed[slot+i] = 1
        bad.write_bytes(changed)
        case(f"nonzero_{i}", bad, new / T, "NONZERO_SLOT")
    bad.write_bytes(adt[:-1])
    case("short_tree", bad, new / T, "INVALID_ADT")
    bad.write_bytes(tc[:-1])
    case("short_bundle", new / A, bad, "INVALID_BUNDLE")

    # Write only the disposable decoded copy. Never encode or repack an image.
    expected = meta["payload"].copy()
    for name in (A, T):
        expected[name] = digest(new / name)
        run("mcopy", "-oi", fat, new / name, "::/" + name)
    run("fsck.fat", "-n", fat)
    with fat.open("rb") as f:
        b = f.read(512)
    u = lambda i, n: int.from_bytes(b[i:i+n], "little")
    clusters = (u(32,4)-u(14,2)-b[16]*u(36,4)) // b[13]
    require(u(11,2) == 512 and b[13] == 2 and clusters == 97526, "geometry")
    back = tmp / "readback"
    require(extract(fat, back) == expected, "readback")
    case("fat_readback", back / A, back / T, "ACCEPT")
    report.update(readback=expected, clusters=clusters, fsck="PASS")
    check_pins()
    report["inputs_rechecked"] = True
    return back


def main():
    require(len(sys.argv) == 1, "no arguments expected")
    report = {}
    checks = run("bash", P8 / "check.sh")
    last = checks.splitlines()[-1]
    require(last.startswith("PASS /"), "P08 host checks")
    stage = Path(last[5:])
    print("60801 host checks passed", stage, flush=True)
    with tempfile.TemporaryDirectory() as tmp:
        back = verify(Path(tmp), stage, report)
        out = Path(tempfile.mkdtemp(prefix="p09a-", dir=W / "out"))
        for name in (A, T):
            target = out / Path(name).name
            shutil.copyfile(back / name, target)
            require(digest(target) == report["readback"][name], target.name)
        (out / "manifest.json").write_text(json.dumps(report, indent=2) + "\n")
        print("PASS", out)


if __name__ == "__main__":
    main()
