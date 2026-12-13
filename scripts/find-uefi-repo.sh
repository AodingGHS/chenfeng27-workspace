#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/find-uefi-repo.log"
mkdir -p "$(dirname "$LOG")"
exec > >(tee "$LOG") 2>&1

GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890" GIT_TERMINAL_PROMPT=0

for r in kvfsrl/uefi-peridot hoshikv/uefi-peridot WaLymT/uefi-peridot kvfsrl/UniXNU-uefi UniXNU/uefi-peridot; do
  code=$(curl -s -o /dev/null -w "%{http_code}" --max-time 15 "https://api.github.com/repos/$r")
  echo "$r -> $code"
done

echo "== search code/name =="
curl -s --max-time 20 "https://api.github.com/search/repositories?q=uefi-peridot" | grep -m5 '"full_name"'
curl -s --max-time 20 "https://api.github.com/search/repositories?q=UniXNU+uefi" | grep -m10 '"full_name"'

echo "== peridot repo's git history for uefi reference =="
cd "$HOME/UniXNU-peridot" 2>/dev/null && grep -rn "uefi" scripts/*.py | head -10
echo "== unixnu.local.toml example =="
sed -n '1,80p' "$HOME/UniXNU/unixnu.example.toml"
echo "FIND_UEFI_DONE"
