#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/sukisu-lookup.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
GW=$(ip route | awk '/^default/ {print $3; exit}')
export HTTP_PROXY="http://$GW:7890" HTTPS_PROXY="http://$GW:7890"
export http_proxy="$HTTP_PROXY" https_proxy="$HTTPS_PROXY"
GH="$HOME/.local/bin/gh"
echo "=== stock images present ==="
ls -l "$W/out"/init_boot_stock.img "$W/out"/boot_stock.img 2>/dev/null
echo
echo "=== SukiSU-Ultra releases ==="
"$GH" api repos/SukiSU-Ultra/SukiSU-Ultra/releases/latest \
  --jq '.tag_name + "  " + .published_at' 2>&1
"$GH" api repos/SukiSU-Ultra/SukiSU-Ultra/releases/latest \
  --jq '.assets[] | "\(.name)  \(.size) bytes  \(.browser_download_url)"' 2>&1 | head -20
echo
echo "=== repository default branch + recent tags ==="
"$GH" api repos/SukiSU-Ultra/SukiSU-Ultra --jq '.default_branch + "  pushed=" + .pushed_at' 2>&1
"$GH" api "repos/SukiSU-Ultra/SukiSU-Ultra/tags?per_page=5" --jq '.[].name' 2>&1
echo "SUKISU_LOOKUP_DONE"
