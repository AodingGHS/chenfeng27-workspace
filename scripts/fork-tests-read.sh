#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/fork-tests-read.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
F="$HOME/UniXNU-fork"
echo "=== CI run status ==="
GW=$(ip route | awk '/^default/ {print $3; exit}')
export HTTPS_PROXY="http://$GW:7890"
"$HOME/.local/bin/gh" run view 49155233248 -R AodingGHS/UniXNU --json status,conclusion --jq '.status + "  " + (.conclusion // "-")' 2>&1
echo
echo "=== test_boot_template.py ==="
cat "$F/scripts/unixnu/test_boot_template.py"
echo
echo "=== boot_template.py (LZMA/memlimit region) ==="
grep -n -B 3 -A 12 'FORMAT_AUTO\|memlimit\|MAX_FV\|lzma' "$F/scripts/unixnu/boot_template.py" | head -60
echo "FORK_TESTS_READ_DONE"
