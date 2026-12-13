#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/find-sm8635-soc.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
GW=$(ip route | awk '/^default/ {print $3; exit}')
export HTTP_PROXY="http://$GW:7890" HTTPS_PROXY="http://$GW:7890"
export http_proxy="$HTTP_PROXY" https_proxy="$HTTPS_PROXY"
GH="$HOME/.local/bin/gh"
echo "=== search repositories named sm8635-common ==="
"$GH" search repos sm8635-common --limit 10 2>&1 | head -20
echo
echo "=== search repositories mentioning sm8635 in UniXNU context ==="
"$GH" search repos "UniXNU sm8635" --limit 10 2>&1 | head -20
echo
echo "=== direct lookups ==="
for r in WaLymT/UniXNU-sm8635-common yehua123-oos/UniXNU-sm8635-common UniXNU/UniXNU-sm8635-common; do
  printf '%-42s ' "$r"
  "$GH" api "repos/$r" --jq '.full_name + "  " + (.pushed_at // "-")' 2>/dev/null || echo "not found"
done
echo "FIND_SM8635_SOC_DONE"
