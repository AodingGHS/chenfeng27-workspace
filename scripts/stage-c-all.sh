#!/usr/bin/env bash
# One command to reproduce the whole stage C chain (toolchain assumed present).
#   bash scripts/stage-c-all.sh
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/stage-c-all.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

echo "===== stage C all $(date) ====="
export PATH="/opt/unixnu-linux/bin:$PATH"
export UNIXNU_TOOLCHAIN=/opt/unixnu-linux
export UNIXNU_UEFI="$HOME/mu-silicium"
GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"

steps=(
  "scripts/ipsw-and-config.sh"
  "scripts/kernel-build.sh"
  "scripts/payload-build6.sh"
  "scripts/images2.sh"
  "scripts/collect-stage-c.sh"
)

for s in "${steps[@]}"; do
  echo "---------- $s ----------"
  bash "$W/$s"
  echo "rc=$? for $s"
done

echo "== ADT copy for reference =="
cp "$HOME/UniXNU/out/chenfeng/payload/stage/EFI/UniXNU/Payloads/kernel.macho.adt" "$W/out/kernel.macho.adt" 2>/dev/null || \
  python3 "$HOME/UniXNU-chenfeng/scripts/make-chenfeng-adt.py" --output "$W/out/kernel.macho.adt" >/dev/null 2>&1
ls -l "$W/out/kernel.macho.adt" 2>/dev/null

echo "===== done $(date) ====="
ls -l "$W/out" | tail -12
