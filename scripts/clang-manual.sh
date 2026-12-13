#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/clang-manual.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
T="/home/sx/UniXNU/out/chenfeng/tree"
CMD="$T/build/native-ufs/compile-command.json"
ls -l "$CMD" 2>/dev/null || { echo "no compile command"; exit 1; }
python3 - "$CMD" > /tmp/cmd.sh <<'PY'
import json, shlex, sys
rec = json.load(open(sys.argv[1]))
args = rec if isinstance(rec, list) else rec['arguments']
print(' '.join(shlex.quote(a) for a in args))
PY
echo "=== command (head) ==="
cut -c1-300 /tmp/cmd.sh
echo
echo "=== run it, full stderr ==="
bash /tmp/cmd.sh > /tmp/manual.out 2>&1
echo "rc=$?"
head -12 /tmp/manual.out
echo "..."
grep -n 'Assertion\|assert\|PLEASE submit\|Stack dump\|error:' /tmp/manual.out | head -8
echo "CLANG_MANUAL_DONE"
