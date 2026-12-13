#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/board-fix.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

cd "$HOME/UniXNU-chenfeng" || exit 1
python3 - <<'EOF'
p = "board.toml"
s = open(p, encoding="utf-8").read()
s = s.replace("Xiaomi Xiaomi Civi 4 Pro", "Xiaomi Civi 4 Pro")
s = s.replace('ENABLE_SECUREBOOT = "1"', 'ENABLE_SECUREBOOT = "0"')
s = s.replace('title = "chenfeng first boot: UniXNU"',
              'title = "chenfeng first boot: UniXNU"')
open(p, "w", encoding="utf-8", newline="\n").write(s)
print("board.toml tidied")
EOF
head -8 board.toml
grep -n "ENABLE_SECUREBOOT" board.toml
echo "BOARD_FIX_DONE"
