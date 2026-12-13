"""Read the default boot entry and its actual files directly from the M1b FAT volume."""
import hashlib
import json
import os
from pathlib import Path
import subprocess
import sys
import tomllib

if not __debug__:
    raise SystemExit("Assertions must be enabled")
img, record, board = map(Path, sys.argv[1:])
manifest = json.loads(record.read_bytes())
config = tomllib.loads(board.read_text())
def check(label, data, expected):
    digest = hashlib.sha256(data).hexdigest()
    if digest != expected:
        raise ValueError(f"{label} got {digest}, expected {expected}")
    print("PASS", label, len(data), digest)

def read(path):
    return subprocess.check_output(
        ["mtype", "-i", str(img)+"@@4096", "::/EFI/UniXNU/"+path],
        env=dict(os.environ, MTOOLS_SKIP_CHECK="1"))

with img.open("rb") as f:
    f.seek(4096)
    check("FAT", f.read(64*1024**2), manifest["payload_sha256"])
menu = tomllib.loads(read("unixnu.toml").decode())
entry, = (e for e in menu["entry"] if e["id"] == menu["boot"]["default"])
assert entry["type"] == "xnu" and entry["path"] == "Payloads/kernel.macho"
assert entry["args"] == manifest["kernel_args"]
args = entry["args"].split()
assert args == config["payload"]["kernel_args"]
handoff = "native-ufs-handoff=1" in args
if handoff:
    assert not any(a.startswith(("native-ufs-adopt=", "native-ufs-dma-bias=", "native-ufs-probe=")) for a in args)
extra = ("native-ufs-handoff=1",) if handoff else (
    "native-ufs-check-only=1", "native-ufs-adopt=3257864192", "native-ufs-dma-bias=34359738368")
for key in ("native-ufs-root=1", "native-ufs-wait=3", *extra):
    assert [v for v in args if v.startswith(key.split("=")[0]+"=")] == [key]
print("PASS default XNU entry and diagnostic arguments")
path = entry["path"]
kernel = read(path)
seal = json.loads(read(path+".crypto-hmac.json"))
check("kernel.macho", kernel, manifest["payload_kernel_sha256"])
assert seal["kernel_sha256"] == manifest["payload_kernel_sha256"]
markers = (b"CFUM v1", b"CFUM missing diagnostic flag", b"chenfeng-ufs-map") if handoff else (
    b"M1b %s wait=%u", b"M1 check: missing diagnostic flag", b"kernel data overlap")
for marker in markers:
    assert marker in kernel
adt = read(path+".adt")
check("ADT", adt, manifest["adt_sha256"])
if handoff:
    size=16+512*24
    assert adt.count(b"chenfeng-ufs-map".ljust(32,b"\0")+size.to_bytes(4,"little")+bytes(size))==1
    print("PASS empty handoff slot and no fixed list or DMA bias")
check("trustcache", read(path+".trustcache"), manifest["trust_cache_sha256"])
assert manifest["trust_cache_sha256"] in config["payload"]["trust_cache_sha256"]
print("PASS packed files. Offline comparison only.")
