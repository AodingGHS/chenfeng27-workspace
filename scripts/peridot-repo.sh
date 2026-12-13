#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/peridot-repo.log"
mkdir -p "$(dirname "$LOG")"
exec > >(tee "$LOG") 2>&1

GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890" GIT_TERMINAL_PROMPT=0
cd "$HOME" || exit 1

if [ ! -d UniXNU-peridot ]; then
  timeout 300 git clone --depth 1 https://github.com/kvfsrl/UniXNU-peridot.git UniXNU-peridot 2>&1 | tail -5
fi
cd UniXNU-peridot 2>/dev/null || { echo "NO REPO"; exit 1; }

echo "== tree (2 levels) =="
find . -maxdepth 2 -not -path "./.git*" | sort | head -60
echo "== board.toml =="
sed -n '1,120p' board.toml 2>/dev/null
echo "== configs =="
ls configs 2>/dev/null
echo "== dts =="
ls dts 2>/dev/null | head
echo "== uefi reference =="
grep -rn "uefi" board.toml configs/* 2>/dev/null | head -20
echo "PERIDOT_REPO_DONE"
