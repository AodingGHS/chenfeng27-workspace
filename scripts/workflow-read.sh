#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/workflow-read.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
F="$HOME/UniXNU-fork/.github/workflows/macos.yml"
echo "=== total lines ==="
wc -l "$F"
echo
echo "=== step names + line numbers ==="
grep -n 'name:\|run:\|Remove proprietary\|Build kernel\|Collect the text logs\|Upload the build logs\|steps:\|kernel\.macho\|WORK\|device' "$F" | head -80
echo "WORKFLOW_READ_DONE"
