#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/link-undefined.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

export PATH="/opt/unixnu-linux/bin:$PATH"
export UNIXNU_TOOLCHAIN=/opt/unixnu-linux
GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"
export EXTRA_CFLAGS="-Wl,-undefined,dynamic_lookup"

cd "$HOME/UniXNU" || exit 1
echo "== rebuild with -Wl,-undefined,dynamic_lookup $(date) =="
time ./unixnu build kernel -D "$HOME/UniXNU-chenfeng" -j 16 2>&1 | tail -40
echo "KERNEL_RC=${PIPESTATUS[0]}"

echo "== did the flag reach the link line? =="
grep -c "undefined,dynamic_lookup" "$HOME/UniXNU/out/chenfeng/logs/kernel.log" 2>/dev/null
echo "== kernel.macho? =="
ls -l "$HOME/UniXNU/out/chenfeng/kernel/" 2>/dev/null
echo "LINK_UNDEFINED_DONE $(date)"
