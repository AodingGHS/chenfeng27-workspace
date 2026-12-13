#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/crumb-probe4.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1

X="$HOME/UniXNU/out/chenfeng/tree/.cache/xnu-work"
echo "=== start_first_cpu (line 440-560) ==="
sed -n '440,560p' "$X/osfmk/arm64/start.s"

echo
echo "=== grep BA_ / VIDEO in start.s ==="
grep -n "BA_\|VIDEO" "$X/osfmk/arm64/start.s" | head -40

echo
echo "=== assym.s with BA_ and Video offsets ==="
find "$HOME/UniXNU/out/chenfeng" -name 'assym.s' 2>/dev/null | head
for f in $(find "$HOME/UniXNU/out/chenfeng" -name 'assym.s' 2>/dev/null | head -3); do
  echo "--- $f ---"
  grep -n "BA_\|VIDEO\|Video" "$f" | head -60
done
echo "CRUMB_PROBE4_DONE"
