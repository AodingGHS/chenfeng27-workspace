#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/virtconsole-1.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

echo "== what the virtio console driver binds to =="
grep -rn "virtio,mmio\|virtio,device\|VRING\|device-id\|match" "$HOME/UniXNU/drivers/VirtioMmioConsole"/*.cpp 2>/dev/null | head -15
echo
echo "== how UniXNU wires a kernel console =="
grep -rn "virtio-console\|virtio_console\|VirtioMmioConsole" "$HOME/UniXNU/scripts"/*.py "$HOME/UniXNU/scripts/unixnu"/*.py 2>/dev/null | head -10
echo
echo "== does the XNU build know a serial/console argument =="
grep -rn "XNU_NATIVE_VIRTIO_CONSOLE" "$HOME/UniXNU/out/chenfeng/tree/scripts/build-xnu-4k-baseline.sh" | head -5
echo "VIRTCONSOLE_PROBE_DONE"
