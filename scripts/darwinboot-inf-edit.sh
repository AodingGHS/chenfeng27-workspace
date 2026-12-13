#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/darwinboot-inf-edit.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
I="$HOME/UniXNU/drivers/DarwinBoot/DarwinBootPkg/Driver/DarwinBoot.inf"
echo "=== current [Protocols] ==="
sed -n '/\[Protocols\]/,/^\[/p' "$I"
cp -f "$I" "$W/build-logs/DarwinBoot.inf.before"

python3 - "$I" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
if 'gEfiPartitionInfoProtocolGuid' in t:
    print('already declared')
    raise SystemExit(0)
start = t.index('[Protocols]')
end = t.index('\n[', start + 1)
block = t[start:end]
add = '  gEfiPartitionInfoProtocolGuid                ## CONSUMES\n'
t = t[:end] + add + t[end:]
p.write_text(t)
print('declared gEfiPartitionInfoProtocolGuid')
PY
echo
echo "=== after ==="
sed -n '/\[Protocols\]/,/^\[/p' "$I"
echo "DARWINBOOT_INF_EDIT_DONE"
