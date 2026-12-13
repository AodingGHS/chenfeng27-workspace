#!/usr/bin/env python3
"""Boot the kernel in QEMU, let it panic, and grab the panic screen over QMP."""
import json
import os
import pathlib
import socket
import subprocess
import time

HOME = pathlib.Path.home()
ESP = HOME / "qemu-esp"
SER = HOME / "qemu-panic-serial.log"
QMP = "/tmp/qmp-panic.sock"
SHOT = HOME / "panic.ppm"

for p in (SER, pathlib.Path(QMP), SHOT):
    p.unlink(missing_ok=True)
subprocess.run(["cp", "/usr/share/AAVMF/AAVMF_VARS.fd", str(HOME / "qemu-vars.fd")], check=True)

cmd = [
    "qemu-system-aarch64", "-M", "virt", "-cpu", "cortex-a72", "-m", "1024", "-smp", "2",
    "-drive", "if=pflash,format=raw,readonly=on,file=/usr/share/AAVMF/AAVMF_CODE.fd",
    "-drive", f"if=pflash,format=raw,file={HOME/'qemu-vars.fd'}",
    "-drive", f"if=none,id=esp,format=raw,readonly=on,file=fat:{ESP}",
    "-device", "virtio-blk-pci,drive=esp",
    "-device", "ramfb",
    "-device", "qemu-xhci", "-device", "usb-kbd", "-nic", "none",
    "-display", "none",
    "-serial", f"file:{SER}",
    "-qmp", f"unix:{QMP},server=on,wait=off",
    "-no-reboot",
]
proc = subprocess.Popen(cmd, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
print("qemu started, waiting for the panic ...", flush=True)
time.sleep(30)

def qmp(commands):
    s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
    s.settimeout(5)
    s.connect(QMP)
    f = s.makefile("rwb")
    f.readline()  # greeting
    f.write(b'{"execute":"qmp_capabilities"}\n'); f.flush(); f.readline()
    for c in commands:
        f.write(json.dumps(c).encode() + b"\n"); f.flush()
        print(f.readline().decode().strip()[:200])
    s.close()

try:
    qmp([
        {"execute": "screendump", "arguments": {"filename": str(SHOT)}},
    ])
except Exception as exc:
    print("qmp error:", exc)

time.sleep(1)
proc.terminate()
try:
    out, _ = proc.communicate(timeout=10)
except subprocess.TimeoutExpired:
    proc.kill(); out, _ = proc.communicate()
print("qemu output:", (out or "")[-300:])
print("screendump:", SHOT, SHOT.stat().st_size if SHOT.exists() else "MISSING")
print("serial size:", SER.stat().st_size if SER.exists() else "MISSING")
