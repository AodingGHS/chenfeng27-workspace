#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/adt-script.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

S="$HOME/UniXNU-peridot/scripts/make-peridot-adt.py"
echo "== entry point / output path =="
grep -n "argparse\|add_argument\|def main\|__main__\|write_bytes\|\.adt\|build/" "$S" | head -30
echo
echo "== tail 40 =="
tail -40 "$S"
echo "ADT_SCRIPT_DONE"
