#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/hostissue.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
F="$HOME/chenfeng-local/drivers/NativeUfs/RootCommands.h"
for fn in 'static IOReturn hostIssue' 'static IOReturn hostAwait' 'static IOReturn hostSubmit'; do
  line=$(grep -n "$fn" "$F" | head -1 | cut -d: -f1)
  echo "=== $fn (line $line) ==="
  [ -n "$line" ] && sed -n "${line},$((line+45))p" "$F"
  echo
done
