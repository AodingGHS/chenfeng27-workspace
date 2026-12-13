#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/tree-scripts.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

T="$HOME/UniXNU/out/chenfeng/tree/scripts"
echo "== scripts present in the assembled tree =="
ls "$T" 2>/dev/null | grep -E "build-(corecrypto|arm-driver|native|mockfs|libpthread)" | sort
echo
echo "== which board.toml archives entries exist =="
python3 - <<'EOF'
import tomllib, tomli_w if False else None
import pathlib, tomllib
dev = pathlib.Path.home() / "UniXNU-chenfeng"
board = tomllib.load(open(dev / "board.toml", "rb"))
tree = pathlib.Path.home() / "UniXNU/out/chenfeng/tree/scripts"
for entry in board.get("kernel", {}).get("archives", []):
    script = entry.split()[0]
    print(("OK   " if (tree / script).is_file() else "MISS ") + entry)
EOF
echo "TREE_SCRIPTS_DONE"
