"""Audit the selected iPhone profile. Keep all synthetic trees in a temporary directory."""
import hashlib
import json
import re
from pathlib import Path
import struct
import subprocess
import tempfile

from check_iphone import DEST, main, validate
from continuous_memory import measure
from check_mr3 import measure_mr3


def check_contiguous(dt, hardware, board, names, bounds):
    for label in ("aligned", "historical_offset", "last"):
        case = bounds[label]
        start, size = int(case["start"], 16), case["length"]
        tree = hardware.with_name(label+".dtb")
        tree.write_bytes(hardware.read_bytes())
        # The baseline now ships /memory@8c0000000; strip it so the synthetic candidate is the only
        # memory node (devicetree.py requires exactly one).
        subprocess.run(["fdtput","-r",tree,"/memory@8c0000000"],check=False)
        node = f"/memory@{start:x}"
        subprocess.run(["fdtput","-c",tree,node],check=True)
        subprocess.run(["fdtput","-t","s",tree,node,"device_type","memory"],check=True)
        cells = [f"{v:x}" for n in (start,size) for v in (n >> 32,n & 0xffffffff)]
        subprocess.run(["fdtput","-t","x",tree,node,"reg",*cells],check=True)
        cfg = dict(board, payload=dict(dram_size=size, adt=dict(owned_memory_size=size)))
        props = chosen(dt.generate(tree,cfg))
        if (props.get("dram-base") != struct.pack("<Q",start)
                or props.get("dram-size") != struct.pack("<Q",size)
                or props.get(names[0]) != struct.pack("<Q",size)
                or any(k in props for k in names[1:])):
            raise ValueError("continuous ADT round trip failed")
        case["adt_roundtrip"] = True
        cfg["payload"]["dram_size"] += 0x200000
        try:
            dt.generate(tree,cfg)
        except dt.Error as error:
            if "payload.dram_size differs" not in str(error):
                raise
        else:
            raise ValueError("inconsistent DRAM size accepted")
        case["mismatch_rejected"] = True
    return bounds


def diagnostic_identity(board, config):
    # The board wrapper and policy are not approved. Check the remaining identity
    # independently, without using the projected board for ADT or patch selection.
    try:
        validate(board, config)
    except ValueError as error:
        if str(error) != "kernel identity or prelink settings changed":
            raise
    else:
        raise ValueError("strict profile now passes, re-evaluate diagnostic assumptions")
    extra = {k:v for k,v in board["kernel"]["prelink"].items() if k not in ("kernelcache_sha256","kernel")}
    expected_tool = {"tool":"scripts/prelink-logged.py",
                     "regression_policy":"kits/chenfeng27/prelink-regression.json"}
    if ({k:v for k,v in extra.items() if k in expected_tool} != expected_tool
            or set(extra) - set(expected_tool) != {"roots","extra_args"}):
        raise ValueError("review changed board settings")
    projected = dict(board, kernel=dict(board["kernel"], prelink={
        "kernelcache_sha256":board["kernel"]["prelink"]["kernelcache_sha256"],
        "kernel":board["kernel"]["prelink"]["kernel"]}))
    validate(projected, config)
    return {"prelink_verified":False,"kernel_built":False,"strict_profile_passed":False}


def chosen(blob):
    # Parse the generated ADT by path. Never retain random-seed or serialize the blob.
    found = []
    def walk(pos, parent):
        props, children = struct.unpack_from("<II", blob, pos)
        pos += 8
        values = {}
        for _ in range(props):
            raw, n = struct.unpack_from("<32sI", blob, pos)
            pos += 36
            name = raw.rstrip(b"\0").decode()
            if name in values or pos+n > len(blob):
                raise ValueError("invalid ADT property")
            values[name] = blob[pos:pos+n]
            pos += (n+3) & ~3
        path = parent + "/" + values["name"].rstrip(b"\0").decode()
        if path == "/device-tree/chosen":
            found.append(values)
        for _ in range(children):
            pos = walk(pos, path)
        return pos
    if walk(0, "") != len(blob) or len(found) != 1:
        raise ValueError("invalid generated ADT")
    return found[0]


def audit(board, plan, hardware, checkout):
    from unixnu import devicetree as dt
    xnu = Path.home()/"chenfeng-local/ios27/xnu"
    report = json.loads((DEST/"report.json").read_bytes())
    def git(folder, *args):
        return subprocess.check_output(["git", "-C", folder, *args], text=True).strip()
    for folder, pin in [(xnu, board["os"]["xnu_revision"]), (checkout, report["unixnu"])]:
        if git(folder, "rev-parse", "HEAD") != pin:
            raise ValueError("source revision changed")
    if hardware.read_bytes() != (DEST/"hardware.dtb").read_bytes():
        raise ValueError("hardware tree differs from the reference")
    names = ["darwinboot-memory-"+s for s in ("size","excluded","outside","outside-kept")]
    names.append("darwinboot-loader-inputs")
    hits = {}
    vm = git(xnu, "show", "HEAD:osfmk/arm64/arm_vm_init.c").splitlines()
    fields = {k: [i for i,line in enumerate(vm,1) if re.search(r"args->"+k+r"\b",line)]
              for k in ("physBase","memSize","memSizeActual","topOfKernelData")}
    if not all(fields.values()):
        raise ValueError("inspect new arm_vm_init.c")
    for key in names:
        match = subprocess.run(["git","-C",xnu,"grep","-l","-F",key,"HEAD","--","osfmk","pexpert","bsd","iokit"],
                               text=True, stdout=subprocess.PIPE)
        if match.returncode not in (0,1):
            raise ValueError("git grep failed")
        hits[key] = dict(source=match.stdout.splitlines(),
                         patches=[p.name for p in plan if key.encode() in p.read_bytes()])
    baseline_adt = dt.generate(hardware, board)
    plain_baseline = chosen(baseline_adt)
    if (plain_baseline["dram-base"] != struct.pack("<Q", 0x8C0000000)
            or plain_baseline["dram-size"] != struct.pack("<Q", 0x200000000)):
        raise ValueError("baseline ADT dram range disagrees with the declared memory node")
    if any(name in plain_baseline for name in names):
        raise ValueError("baseline ADT carries unexpected darwinboot fields")
    baseline_error = None
    # Positive control only. Never write a candidate address into the board or shipped DTB.
    sample = hardware.with_name("control.dtb")
    sample.write_bytes(hardware.read_bytes())
    subprocess.run(["fdtput","-r",sample,"/memory@8c0000000"],check=False)
    node = "/memory@100000000"
    def put(*args):
        subprocess.run(["fdtput", *args], check=True)
    put("-c", sample, node)
    put("-t","s",sample,node,"device_type","memory")
    put("-t","x",sample,node,"reg","1","0","0","10000000")
    plain = chosen(dt.generate(sample,board))
    if any(n in plain for n in names) or plain["dram-base"] != struct.pack("<Q",1<<32) or plain["dram-size"] != struct.pack("<Q",1<<28):
        raise ValueError("unexpected generator defaults")
    options = dict(owned_memory_size=1<<28,owned_memory_excluded_ranges=2,
                   owned_memory_outside_ranges=3,owned_memory_outside_reserved=["0x1000:0x1000"],
                   loader_inputs=True)
    control = chosen(dt.generate(sample,dict(board,payload={"adt":options})))
    expected = [struct.pack("<Q",1<<28),bytes(32),bytes(48),struct.pack("<QQ",4096,4096),bytes(64)]
    if [control[k] for k in names] != expected:
        raise ValueError("ADT control property mismatch")
    put("-t","x",sample,node,"reg","1","0","0","10000000","2","0","0","10000000")
    try:
        dt.generate(sample,board)
    except dt.Error as e:
        if "one contiguous DRAM range" not in str(e):
            raise
    else:
        raise ValueError("multi-range control accepted")
    result = dict(profile=board["os"]["name"], xnu=board["os"]["xnu_revision"],
                  unixnu=report["unixnu"], hardware_sha256=hashlib.sha256(hardware.read_bytes()).hexdigest(),
                  memory_nodes=[n.name for n in dt.read_fdt(hardware.read_bytes()).children
                                if n.strings("device_type")==["memory"] and n.enabled()],
                  baseline_error=baseline_error, baseline_adt_generated=baseline_error is None,
                  baseline_dram_base=hex(0x8C0000000), baseline_dram_size=hex(0x200000000),
                  synthetic_single_range=True, synthetic_multi_range_rejected=True,
                  continuous_control=check_contiguous(dt,hardware,board,names,measure()),
                  mr3_control=check_contiguous(dt,hardware,board,names,measure_mr3()),
                  synthetic_default_properties=[k for k in names if k in plain],
                  synthetic_explicit_lengths={k:len(control[k]) for k in names},
                  literal_hits=hits, arm_vm_init_field_lines=fields,
                  patch_series=[dict(name=p.name,sha256=hashlib.sha256(p.read_bytes()).hexdigest()) for p in plan],
                  current_patch_count=len(plan), previous_patch_count=report["planned_patch_count"],
                  unapproved_prelink=board["kernel"]["prelink"], strict_profile_passed=False, boot_ready=False)
    (hardware.parent/"audit.json").write_text(json.dumps(result,indent=2)+"\n")


if __name__ == "__main__":
    with tempfile.TemporaryDirectory() as folder:
        main(audit=audit, destination=Path(folder), validator=diagnostic_identity)
        data = (Path(folder)/"audit.json").read_bytes()
        (DEST/"adt-memory.json").write_bytes(data)
        print(json.loads(data)["literal_hits"])
