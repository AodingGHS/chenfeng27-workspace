#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/sukisu-assets.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
GW=$(ip route | awk '/^default/ {print $3; exit}')
export HTTP_PROXY="http://$GW:7890" HTTPS_PROXY="http://$GW:7890"
export http_proxy="$HTTP_PROXY" https_proxy="$HTTPS_PROXY"
GH="$HOME/.local/bin/gh"
echo "=== all assets of v3.0.0 ==="
"$GH" api repos/SukiSU-Ultra/SukiSU-Ultra/releases/latest \
  --jq '.assets[] | "\(.name)\t\(.size)\t\(.browser_download_url)"' 2>&1
echo
echo "=== releases list (tags) ==="
"$GH" api "repos/SukiSU-Ultra/SukiSU-Ultra/releases?per_page=3" \
  --jq '.[] | .tag_name + "  assets=" + (.assets|length|tostring)' 2>&1
echo "SUKISU_ASSETS_DONE"
