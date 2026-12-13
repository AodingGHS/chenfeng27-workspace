#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/stage-a-inspect.log"
mkdir -p "$(dirname "$LOG")"
exec > >(tee "$LOG") 2>&1

echo "===== A. UniXNU repo top level + submodules ====="
cd "$HOME/UniXNU" || exit 1
ls -a | head -30
echo "--- .gitmodules ---"
cat .gitmodules 2>/dev/null
echo "--- configs dir? ---"
ls -d configs kits profiles feeds.toml components.toml 2>/dev/null

echo
echo "===== B. peridot device repo full tree ====="
cd "$HOME/UniXNU-peridot" || exit 1
find . -not -path "./.git/*" -type f | sort | head -60
echo "--- board.toml tail (payload section) ---"
sed -n '120,240p' board.toml

echo
echo "===== C. examples / templates in UniXNU ====="
cd "$HOME/UniXNU" || exit 1
find examples templates kits -maxdepth 2 -type f 2>/dev/null | head -40

echo
echo "===== D. how font/UI deps look: UniXNU.inf ====="
sed -n '1,70p' package/UniXNUPkg/Application/UniXNU/UniXNU.inf
echo "STAGE_A_INSPECT_DONE"
