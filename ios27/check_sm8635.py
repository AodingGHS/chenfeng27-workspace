"""Offline SM8635 configuration and stock FDT cross-check. Does not build a payload."""
import hashlib
import json
import os
from pathlib import Path
import struct
import subprocess
import sys
import tempfile
import tomllib

root = Path(__file__).resolve().parents[1]
DEFAULT_REPO = Path(os.getenv("UNIXNU_ROOT", Path.home() / "UniXNU-fork")).resolve()
repo = DEFAULT_REPO
soc = root / "device-repos/UniXNU-sm8635-common"
device = root / "device-repos/UniXNU-chenfeng27"
output = root / "build-logs/sm8635"
_LOADED_SCRIPT_PATHS = []


def bind_repo(path):
    """Load the unixnu package fresh from ``path``.

    check_iphone.py runs this module inside a temporary CLI tree that is deleted afterwards.
    Keeping module-level imports from the first call would leave sys.path and the cached package
    pointing at that deleted directory on the next in-process run, so every invocation rebinds.
    """
    global repo, dt, patches, parser, Context
    path = Path(path).resolve()
    for entry in _LOADED_SCRIPT_PATHS:
        while entry in sys.path:
            sys.path.remove(entry)
    _LOADED_SCRIPT_PATHS.clear()
    for name in list(sys.modules):
        if name == "unixnu" or name.startswith("unixnu."):
            del sys.modules[name]
    scripts = str(path / "scripts")
    sys.path.insert(0, scripts)
    _LOADED_SCRIPT_PATHS.append(scripts)
    repo = path
    from unixnu import devicetree as dt_module, patches as patches_module
    from unixnu.cli import parser as parser_module
    from unixnu.config import Context as ContextClass
    dt, patches, parser, Context = dt_module, patches_module, parser_module, ContextClass


bind_repo(DEFAULT_REPO)


def require(ok, message):
    if not ok:
        raise ValueError(message)


def child(tree, name):
    found, = (n for n in tree.children if n.name == name)
    return found


def stock_fdt():
    blob = (root / "out/chenfeng-firmware.dtb").read_bytes()
    candidates = {}
    off = 0
    while off < len(blob):
        magic, size = struct.unpack_from(">II", blob, off)
        require(magic == 0xd00dfeed and 40 <= size <= len(blob)-off, "invalid FDT container")
        raw = blob[off:off+size]
        tree = dt.read_fdt(raw)
        ident = tuple(tree.cells("qcom,msm-id"))
        require(ident not in candidates, "ambiguous hardware revision")
        candidates[ident] = raw
        off += size
    raw = candidates[(0x266, 0x10000)]
    digest = hashlib.sha256(raw).hexdigest()
    require(digest == tomllib.loads((soc/"soc.toml").read_text())["soc"]["source_revision"], "stock SHA mismatch")
    require("qcom,cliffs" in dt.read_fdt(raw).strings("compatible"), "not Cliffs")
    return raw, digest


def firmware():
    raw, digest = stock_fdt()
    return dt.read_fdt(raw), digest


def check(stock, board):
    bus = child(stock, "soc")
    target = child(board, "soc")
    cpus = child(board, "cpus")
    orig = child(stock, "cpus")
    cores = [n for n in orig.children if n.name.startswith("cpu@")]
    require(len(cores) == len(cpus.children) == 8, "CPU count")
    for cpu in cores:
        compiled = child(cpus, cpu.name)
        for k in ("reg", "compatible", "enable-method", "device_type"):
            require(cpu.properties[k] == compiled.properties[k], cpu.name+" "+k)
    require([n.name for n in cpus.children if n.enabled()] == ["cpu@0"], "expected boot CPU only")
    affinity = {n.scalar("phandle"): dt.registers(n)[0][0] for n in cores}
    groups = [[affinity[c.scalar("cpu")] for c in cluster.children]
              for cluster in child(orig, "cpu-map").children]
    require(sorted(sum(groups, [])) == sorted(affinity.values()), "invalid stock CPU topology")
    for name, keys in [("psci", ("compatible","method")), ("timer", ("compatible","interrupts","clock-frequency")),
                       ("interrupt-controller@17100000", ("compatible","#interrupt-cells","redistributor-stride","interrupts")),
                       ("ufshc@1d84000", ("compatible","reg-names","interrupts","status"))]:
        a = child(bus, name)
        b = child(board if name in ("psci","timer") else target, name)
        for k in keys:
            require(a.properties[k] == b.properties[k], name+" "+k)
        if "reg" in a.properties:
            def ranges(n):
                return [(dt.physical(n.parent, addr, size), size) for addr,size in dt.registers(n)]
            require(ranges(a) == ranges(b), name+" ranges")
    freq = cpus.scalar("timebase-frequency")
    require(freq == child(bus,"timer").scalar("clock-frequency"), "CPU timebase")
    require(child(bus,"interrupt-controller@17100000").scalar("phandle") == bus.scalar("interrupt-parent"), "stock IRQ parent")
    handles = {n.scalar("phandle"):n for n in board.walk() if "phandle" in n.properties}
    exports = {n.strings("unixnu,adt-name")[0]:n for n in board.walk()
               if n.enabled() and "unixnu,adt-name" in n.properties}
    require(set(exports) == {"intc","timer"}, "unexpected hardware export")
    base, size = dt.arm_io_window(list(exports.values()))
    converted = {k:dict(dt.hardware_properties(n, handles, base)) for k,n in exports.items()}
    require(converted["timer"]["interrupt-parent"] == converted["intc"]["phandle"], "timer interrupt parent")
    regs = [(base+offset,length) for offset,length in struct.iter_unpack("<QQ",converted["intc"]["reg"])]
    require(regs == dt.registers(child(bus,"interrupt-controller@17100000")), "GIC translation")
    require(converted["intc"]["compatible"] == b"arm,gic-v3\0", "ArmCpu compatible")
    require(struct.unpack("<Q",converted["intc"]["redistributor-stride"]) == (0x40000,), "GICR stride")
    require(all(base <= a and a+n <= base+size for a,n in regs), "GIC outside arm-io")
    return dict(cpu_groups=groups, enabled=["cpu@0"], hz=freq, exports=sorted(exports),
                arm_io_window=[hex(base),hex(size)], gic=[[hex(a),hex(b)] for a,b in regs])


def main(*, profile=None, destination=output, checkout=None, validate=None, audit=None,
         repo_root=None):
    bind_repo(repo_root or repo)
    if checkout is None:
        checkout = repo
    cli_repo = repo
    stock, digest = firmware()
    destination.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory() as temp:
        args = ["-D", str(device), "--out", temp]
        if profile:
            args.extend(["--os", profile])
        def cli(*cmd):
            return subprocess.check_output(
                [sys.executable, "-B", str(cli_repo / "unixnu"), *cmd, *args],
                cwd=cli_repo, text=True)
        cli("defconfig", "chenfeng27_defconfig")
        status = json.loads(cli("status","--json"))
        require(status["configured"] and Path(status["profiles"]["soc"]).resolve() == soc, "wrong SoC profile")
        config = Path(status["config_path"]).read_text()
        require("CONFIG_XNU_NATIVE_ARCH_TIMER=y" in config and "CONFIG_XNU_NATIVE_UFS=y" not in config, "driver configuration")
        ctx = Context(parser().parse_args(["status", *args]))
        plan = patches.plan(ctx, {})
        require(all("sm8550" not in str(p).lower() for p in plan), "unexpected SM8550 series")
        require("XnuPrelink" in ctx.board["components"]["include"], "XnuPrelink absent")
        ctx.logs.mkdir(parents=True,exist_ok=True)
        blob = dt.compile_hardware(ctx).read_bytes()
        tree = dt.read_fdt(blob)
        result = check(stock,tree)
        for node,key in [(child(tree,"timer"),"clock-frequency"), (child(child(tree,"soc"),"ufshc@1d84000"),"status")]:
            saved = node.properties[key]
            node.properties[key] = b"okay\0" if key == "status" else bytes(4)
            try:
                check(stock,tree)
            except ValueError:
                pass
            else:
                raise RuntimeError("negative test missed "+key)
            finally:
                node.properties[key] = saved
        result.update(stock_sha256=digest,unixnu=subprocess.check_output(["git","-C",str(checkout),"rev-parse","HEAD"],text=True).strip(),
                      profile=ctx.board["board"]["os_profile"], ipsw=ctx.board["ipsw"]["product"],
                      planned_patch_count=len(plan),sm8635_config=True,negative_tests=2,payload_tested=False)
        if validate:
            require(status["board"] == ctx.board, "inconsistent CLI and Python profiles")
            result.update(validate(ctx.board, config))
        (destination/"hardware.dtb").write_bytes(blob)
        if audit:
            audit(ctx.board, plan, destination/"hardware.dtb", checkout)
        (destination/"resolved.config").write_text(config)
        (destination/"report.json").write_text(json.dumps(result,indent=2)+"\n")
        print(json.dumps(result))


if __name__ == "__main__":
    main()
