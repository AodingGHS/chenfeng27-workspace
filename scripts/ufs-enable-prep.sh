#!/usr/bin/env bash
# Inspect the stock DTBO and peridot's board DTS for the UFS nodes the SM8635 board needs to
# enable its controller. Offline only: read existing artifacts and public repos.
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/ufs-enable-prep.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
GW=$(ip route | awk '/^default/ {print $3; exit}')
export HTTP_PROXY="http://$GW:7890" HTTPS_PROXY="http://$GW:7890"
export http_proxy="$HTTP_PROXY" https_proxy="$HTTPS_PROXY"
GH="$HOME/.local/bin/gh"

echo "=== dtbo_stock present? ==="
ls -l "$W/out/dtbo_stock.img" 2>/dev/null || echo missing

echo
echo "=== our sm8635.dtsi ufs node ==="
awk '/ufs:|ufshc@/{f=1} f{print} /};/{if(f) c++} c>=2{exit}' \
  "$W/device-repos/UniXNU-sm8635-common/dts/sm8635.dtsi" | head -40

echo
echo "=== peridot board dts: ufs enables ==="
"$GH" api repos/WaLymT/UniXNU-peridot/contents/dts/peridot.dts --jq '.content' 2>/dev/null | base64 -d 2>/dev/null | grep -n -B 2 -A 8 'ufs\|&ufs' | head -40
echo
echo "=== peridot board.toml storage/UFS hints ==="
"$GH" api repos/WaLymT/UniXNU-peridot/contents/board.toml --jq '.content' 2>/dev/null | base64 -d 2>/dev/null | grep -n -i -B 2 -A 4 'ufs\|shengsource\|storage' | head -30
echo "UFS_ENABLE_PREP_DONE"
