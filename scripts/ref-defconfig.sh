#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/ref-defconfig.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890" GIT_TERMINAL_PROMPT=0
cd "$HOME" || exit 1

for repo in 3364789753/UniXNU-odin qine233/UniXNU-odin; do
  name=ref-$(basename "$repo")
  [ -d "$name" ] && continue
  timeout 180 git clone --depth 1 "https://github.com/$repo.git" "$name" 2>&1 | tail -3
done

for d in ref-*; do
  [ -d "$d" ] || continue
  echo "== $d =="
  find "$d" -maxdepth 2 -name "*_defconfig" | head -5
  f=$(find "$d" -maxdepth 3 -name "*_defconfig" | head -1)
  [ -n "$f" ] && { echo "--- $f ---"; cat "$f"; }
done
echo "REF_DEFCONFIG_DONE"
