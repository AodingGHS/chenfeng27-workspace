#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/walymt-dtsi.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
GW=$(ip route | awk '/^default/ {print $3; exit}')
export HTTP_PROXY="http://$GW:7890" HTTPS_PROXY="http://$GW:7890"
GH="$HOME/.local/bin/gh"
"$GH" api repos/WaLymT/UniXNU-sm8635-common/contents/dts/sm8635.dtsi --jq '.content' 2>/dev/null | base64 -d 2>/dev/null > /tmp/walymt-sm8635.dtsi
echo "lines: $(wc -l < /tmp/walymt-sm8635.dtsi)"
echo
grep -n -B 2 -A 12 -E 'apps_smmu|ufsphy|ufshc@' /tmp/walymt-sm8635.dtsi | head -80
echo "WALYMT_DTSI_DONE"
