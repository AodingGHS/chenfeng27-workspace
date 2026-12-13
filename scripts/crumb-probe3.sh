#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/crumb-probe3.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1

X="$HOME/UniXNU/out/chenfeng/tree/.cache/xnu-work"
echo "=== _start / ENTRY symbols in start.s ==="
grep -n "LEXT(\|EXT(_start)\|ENTRY(\|global\|EXPORT" "$X/osfmk/arm64/start.s" | head -60

echo
echo "=== context around _start ==="
n=$(grep -n "^LEXT(_start)" "$X/osfmk/arm64/start.s" | head -1 | cut -d: -f1)
echo "_start at line: $n"
if [ -n "$n" ]; then
  sed -n "${n},$((n+90))p" "$X/osfmk/arm64/start.s"
fi
echo "CRUMB_PROBE3_DONE"
