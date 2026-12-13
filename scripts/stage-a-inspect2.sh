#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/stage-a-inspect2.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

echo "===== B. peridot device repo full tree ====="
cd "$HOME/UniXNU-peridot" || exit 1
find . -not -path "./.git/*" -type f | sort | head -60
echo "--- board.toml 120-260 ---"
sed -n '120,260p' board.toml

echo
echo "===== C. examples / templates / kits ====="
cd "$HOME/UniXNU" || exit 1
find examples templates -maxdepth 2 -type f 2>/dev/null | head -40
ls kits 2>/dev/null

echo
echo "===== D. UniXNU.inf ====="
sed -n '1,70p' package/UniXNUPkg/Application/UniXNU/UniXNU.inf

echo
echo "===== E. does 'unixnu defconfig' need configs dir? ====="
grep -rn "defconfig" unixnu scripts/*.py 2>/dev/null | head -20
echo "DONE2"
