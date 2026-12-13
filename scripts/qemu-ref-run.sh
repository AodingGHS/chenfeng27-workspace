#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/qemu-ref-run.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

export PATH="/opt/unixnu-linux/bin:$PATH"
export UNIXNU_TOOLCHAIN=/opt/unixnu-linux
export UNIXNU_UEFI="$HOME/mu-silicium"
GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"

cd "$HOME/UniXNU/out/qemu/tree" || exit 1
echo "=== run-qemu $(date) ==="
timeout 200 python3 "$HOME/UniXNU-qemu/scripts/run-qemu.py" --seconds 90 2>&1 | tail -25
echo "rc=$?"
echo "== run dir =="
RUN=$(ls -dt "$HOME/UniXNU/out/qemu/run/"*/ 2>/dev/null | head -1)
echo "run dir: $RUN"
ls -l "$RUN" 2>/dev/null | head -12
echo "== serial tail =="
tail -40 "$RUN/serial.log" 2>/dev/null | tr -d '\000'
echo "QEMU_REF_RUN_DONE $(date)"
