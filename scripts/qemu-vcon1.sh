#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/qemu-vcon1.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

ESP="$HOME/qemu-esp"
SER="$HOME/qemu-vcon-serial.log"
SOCK="/tmp/vcon.sock"
rm -f "$SER" "$SOCK"
cp /usr/share/AAVMF/AAVMF_VARS.fd "$HOME/qemu-vars.fd"

python3 - "$ESP" "$SER" "$SOCK" <<'PYEOF'
import os, socket, subprocess, sys, threading, time

esp, serial, sock = sys.argv[1:4]
captured = bytearray()

def reader():
    deadline = time.time() + 70
    while time.time() < deadline and not os.path.exists(sock):
        time.sleep(0.2)
    try:
        s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
        s.settimeout(1.5)
        s.connect(sock)
        print("console socket connected", flush=True)
        while time.time() < deadline:
            try:
                chunk = s.recv(4096)
            except socket.timeout:
                continue
            if not chunk:
                break
            captured.extend(chunk)
        s.close()
    except Exception as exc:
        print("socket reader:", exc, flush=True)

threading.Thread(target=reader, daemon=True).start()

# exactly the device set the working qemu-run.py uses, plus a virtio-mmio console
cmd = [
    "qemu-system-aarch64",
    "-M", "virt",
    "-cpu", "cortex-a72",
    "-m", "1024",
    "-smp", "2",
    "-drive", "if=pflash,format=raw,readonly=on,file=/usr/share/AAVMF/AAVMF_CODE.fd",
    "-drive", f"if=pflash,format=raw,file={os.path.expanduser('~/qemu-vars.fd')}",
    "-drive", f"if=none,id=esp,format=raw,readonly=on,file=fat:{esp}",
    "-device", "virtio-blk-pci,drive=esp",
    "-device", "virtio-serial-device,bus=virtio-mmio-bus.0",
    "-chardev", f"socket,id=vcon,path={sock},server=on,wait=off",
    "-device", "virtconsole,chardev=vcon",
    "-device", "ramfb",
    "-device", "qemu-xhci", "-device", "usb-kbd",
    "-nic", "none",
    "-display", "none",
    "-serial", f"file:{serial}",
    "-monitor", "none",
    "-no-reboot",
]
print("qemu:", " ".join(cmd), flush=True)
proc = subprocess.Popen(cmd, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
time.sleep(65)
proc.terminate()
try:
    out, _ = proc.communicate(timeout=15)
except subprocess.TimeoutExpired:
    proc.kill(); out, _ = proc.communicate()
print("qemu output:", (out or "")[-500:])

time.sleep(1)
data = bytes(captured)
print("virtio-console bytes:", len(data), flush=True)
if data:
    print("----- console text -----")
    print(data.decode("utf-8", "replace")[:8000])
PYEOF

echo "===== serial tail ====="
tail -30 "$SER" 2>/dev/null | tr -d '\000'
echo "QEMU_VCON1_DONE $(date)"
