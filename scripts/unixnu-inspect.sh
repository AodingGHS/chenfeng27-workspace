#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/unixnu-inspect.log"
mkdir -p "$(dirname "$LOG")"
exec > >(tee "$LOG") 2>&1

cd "$HOME/UniXNU" || exit 1
echo "== devices.toml (head 120) =="
sed -n '1,120p' devices.toml
echo
echo "== grep peridot / shennong / chenfeng =="
grep -n -i "peridot\|shennong\|chenfeng\|cliffs\|sm8635" devices.toml components.toml | head -30
echo
echo "== templates =="
find templates -maxdepth 2 | head -40
echo
echo "== package tree =="
find package -maxdepth 3 -type d | head -40
echo
echo "== drivers tree =="
find drivers -maxdepth 3 -type d | head -30
echo
echo "== unixnu --help =="
./unixnu --help 2>&1 | head -40
echo "INSPECT_DONE"
