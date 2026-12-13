#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/sm8635-soc-data.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
GW=$(ip route | awk '/^default/ {print $3; exit}')
export HTTP_PROXY="http://$GW:7890" HTTPS_PROXY="http://$GW:7890"
export http_proxy="$HTTP_PROXY" https_proxy="$HTTPS_PROXY"
GH="$HOME/.local/bin/gh"
R="WaLymT/UniXNU-sm8635-common"
echo "=== full commit sha ==="
"$GH" api "repos/$R/commits?per_page=1" --jq '.[0].sha' 2>&1
echo "=== configs/sm8635.config ==="
"$GH" api "repos/$R/contents/configs/sm8635.config" --jq '.content' 2>/dev/null | base64 -d 2>/dev/null
echo "=== dtsi head (first 60 lines) ==="
"$GH" api "repos/$R/contents/dts/sm8635.dtsi" --jq '.content' 2>/dev/null | base64 -d 2>/dev/null | head -60
echo
echo "=== peridot device repo (reference for the same SoC) ==="
"$GH" api repos/WaLymT/UniXNU-peridot --jq '.full_name + "  " + .pushed_at' 2>&1
"$GH" api "repos/WaLymT/UniXNU-peridot/contents/board.toml" --jq '.content' 2>/dev/null | base64 -d 2>/dev/null | head -40
echo "SM8635_SOC_DATA_DONE"
