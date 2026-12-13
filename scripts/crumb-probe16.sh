#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/crumb-probe16.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
U="$HOME/UniXNU"
echo "=== patches touching osfmk/arm64/start.s ==="
grep -l "osfmk/arm64/start.s" "$U"/patches/xnu/*.patch 2>/dev/null
echo
echo "=== exact _start text (lines 208-240) ==="
sed -n '208,240p' "$U/out/chenfeng/tree/.cache/xnu-work/osfmk/arm64/start.s" | cat -A | sed -n '1,40p' > /dev/null
sed -n '208,240p' "$U/out/chenfeng/tree/.cache/xnu-work/osfmk/arm64/start.s"
echo
echo "=== git status of the tree (should be clean or full of patch mods) ==="
git -C "$U/out/chenfeng/tree/.cache/xnu-work" status --porcelain | head -20
echo "count:"; git -C "$U/out/chenfeng/tree/.cache/xnu-work" status --porcelain | wc -l
echo
echo "=== is start.s modified in the tree? ==="
git -C "$U/out/chenfeng/tree/.cache/xnu-work" diff --stat -- osfmk/arm64/start.s
echo "CRUMB_PROBE16_DONE"
