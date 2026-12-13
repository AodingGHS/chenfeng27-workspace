#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/qemu-ref-run4.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

REPO="$HOME/UniXNU-qemu"
mkdir -p "$REPO/drivers"
[ -e "$REPO/drivers/DarwinBoot" ] || ln -s "$HOME/UniXNU/drivers/DarwinBoot" "$REPO/drivers/DarwinBoot"
ls -l "$REPO/drivers/" | head -3

rm -f "$HOME/toolchain"
ln -s "$HOME/UniXNU/out/qemu/toolchain" "$HOME/toolchain"
export UNIXNU_EDK2="$HOME/UniXNU/out/feeds/mu_basecore-89034cbb"
GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"

cd "$HOME/UniXNU/out/qemu/tree" || exit 1
echo "=== run-qemu $(date) ==="
timeout 260 python3 "$HOME/UniXNU-qemu/scripts/run-qemu.py" --seconds 100 2>&1 | tail -18
echo "rc=$?"
RUN=$(ls -dt "$HOME/UniXNU/out/qemu/run/"*/ 2>/dev/null | head -1)
echo "run dir: $RUN"
ls -l "$RUN" 2>/dev/null | head -12
echo "== serial tail =="
tail -70 "$RUN/serial.log" 2>/dev/null | tr -d '\000'
echo "QEMU_REF_RUN4_DONE $(date)"
