#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/virtconsole-run.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

ESP="$HOME/qemu-esp"
SER="$HOME/qemu-serial.log"
SOCK="/tmp/vcon.sock"

echo "===== refresh the ESP kernel ====="
cp "$HOME/UniXNU/out/chenfeng/kernel/kernel.macho" "$ESP/EFI/UniXNU/Payloads/kernel.macho"
ls -l "$ESP/EFI/UniXNU/Payloads/kernel.macho"

echo "===== does QEMU accept a virtio-mmio serial device? ====="
rm -f "$SOCK"
timeout 8 qemu-system-aarch64 -M virt,gic-version=3 -cpu max -smp 2 -m 1G \
  -device virtio-serial-device,bus=virtio-mmio-bus.0 \
  -chardev socket,id=vc,path="$SOCK",server=on,wait=off \
  -device virtconsole,chardev=vc \
  -display none -monitor none -serial null 2>&1 | head -6
echo "probe rc=$?"

echo "===== boot with the virtio console socket captured ====="
rm -f "$SOCK" "$SER"
cp /usr/share/AAVMF/AAVMF_VARS.fd "$HOME/qemu-vars.fd"

python3 - "$ESP" "$SER" "$SOCK" <<'PYEOF'
import os, socket, subprocess, sys, time, threading

esp, serial, sock = sys.argv[1], sys.argv[2], sys.argv[3]
captured = bytearray()

def reader():
    deadline = time.time() + 75
    while time.time() < deadline and not os.path.exists(sock):
        time.sleep(0.2)
    try:
        s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
        s.settimeout(2)
        s.connect(sock)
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

t = threading.Thread(target=reader, daemon=True)
t.start()

cmd = [
    "qemu-system-aarch64", "-M", "virt,gic-version=3", "-cpu", "max", "-smp", "2", "-m", "1G",
    "-drive", "if=pflash,format=raw,readonly=on,file=/usr/share/AAVMF/AAVMF_CODE.fd",
    "-drive", f"if=pflash,format=raw,file={os.path.expanduser('~/qemu-vars.fd')}",
    "-drive", f"file=fat:ro:{esp},format=raw,if=virtio,readonly=on",
    "-device", "virtio-serial-device,bus=virtio-mmio-bus.1",
    "-chardev", f"socket,id=vc,path={sock},server=on,wait=off",
    "-device", "virtconsole,chardev=vc",
    "-device", "ramfb",
    "-display", "none", "-monitor", "none",
    "-serial", f"file:{serial}",
]
proc = subprocess.Popen(cmd, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
time.sleep(70)
proc.terminate()
try:
    out, _ = proc.communicate(timeout=15)
except subprocess.TimeoutExpired:
    proc.kill()
    out, _ = proc.communicate()
print("qemu stderr:", (out or "")[-600:])

t.join(timeout=10)
data = bytes(captured)
print("virtio-console bytes:", len(data))
if data:
    try:
        text = data.decode("utf-8", "replace")
    except Exception:
        text = ""
    print("----- virtio console text -----")
    print(text[:6000])
PYEOF

echo "===== serial (firmware + UniXNU + DarwinBoot) ====="
tail -25 "$SER" 2>/dev/null | tr -d '\000'
echo "VIRTCONSOLE_RUN_DONE $(date)"
