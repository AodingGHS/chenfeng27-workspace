#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/sm8635-soc-inspect.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
GW=$(ip route | awk '/^default/ {print $3; exit}')
export HTTP_PROXY="http://$GW:7890" HTTPS_PROXY="http://$GW:7890"
export http_proxy="$HTTP_PROXY" https_proxy="$HTTPS_PROXY"
GH="$HOME/.local/bin/gh"
R="WaLymT/UniXNU-sm8635-common"
echo "=== metadata ==="
"$GH" api "repos/$R" --jq '.full_name + "  default=" + .default_branch + "  pushed=" + .pushed_at' 2>&1
echo "=== latest commit ==="
"$GH" api "repos/$R/commits?per_page=3" --jq '.[] | .sha[0:12] + "  " + (.commit.message | split("\n")[0])' 2>&1
echo
echo "=== tree ==="
"$GH" api "repos/$R/git/trees/HEAD?recursive=1" --jq '.tree[] | select(.type=="blob") | .path' 2>&1 | head -40
echo
echo "=== soc.toml ==="
"$GH" api "repos/$R/contents/soc.toml" --jq '.content' 2>/dev/null | base64 -d 2>/dev/null | head -30
echo "=== README head ==="
"$GH" api "repos/$R/contents/README.md" --jq '.content' 2>/dev/null | base64 -d 2>/dev/null | head -25
echo "SM8635_SOC_INSPECT_DONE"
