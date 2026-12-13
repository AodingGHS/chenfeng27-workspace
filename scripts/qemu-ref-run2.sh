#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/qemu-ref-run2.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

export UNIXNU_EDK2="$HOME/UniXNU/out/feeds/mu_basecore-89034cbb"
export UNIXNU_TOOLCHAIN=/opt/unixnu-linux
[ -e "$HOME/toolchain" ] || ln -s /opt/unixnu-linux "$HOME/toolchain"
ln -sf /opt/unixnu-linux/lld-link "$HOME/toolchain/lld-link" 2>/dev/null
ls -l "$HOME/toolchain/lld-link" "$HOME/toolchain" 2>/dev/null | head -3
GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"

cd "$HOME/UniXNU/out/qemu/tree" || exit 1
echo "=== run-qemu $(date) ==="
timeout 260 python3 "$HOME/UniXNU-qemu/scripts/run-qemu.py" --seconds 100 2>&1 | tail -20
echo "rc=$?"
RUN=$(ls -dt "$HOME/UniXNU/out/qemu/run/"*/ 2>/dev/null | head -1)
echo "run dir: $RUN"
ls -l "$RUN" 2>/dev/null | head -12
echo "== serial tail =="
tail -50 "$RUN/serial.log" 2>/dev/null | tr -d '\000'
echo "QEMU_REF_RUN2_DONE $(date)"
