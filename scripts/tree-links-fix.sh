#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/tree-links-fix.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
T="$HOME/UniXNU/out/chenfeng/tree"
D="$HOME/chenfeng-local/drivers"
echo "T=$T"
echo "local drivers:"
ls -ld "$D/NativeUfs" "$D/ShengUfs" 2>&1
echo
echo "tree drivers (before):"
ls -ld "$T/drivers/NativeUfs" "$T/drivers/ShengUfs" 2>&1
echo
echo "=== force both links to the local NativeUfs directory ==="
rm -rf "$T/drivers/NativeUfs" "$T/drivers/ShengUfs"
ln -s "$D/NativeUfs" "$T/drivers/NativeUfs"
ln -s "$D/NativeUfs" "$T/drivers/ShengUfs"
ls -ld "$T/drivers/NativeUfs" "$T/drivers/ShengUfs"
echo
echo "=== wrapper run ==="
cd "$T" || exit 1
bash scripts/build-native-ufs.sh > /tmp/wrap2.log 2>&1
echo "rc=$?"
echo "--- log head ---"
head -6 /tmp/wrap2.log
echo "--- errors ---"
grep -n 'error:' /tmp/wrap2.log | head -5
echo "--- objects ---"
ls -lt --time-style=+%H:%M "$T/build/native-ufs/" 2>/dev/null | head -6
echo "--- archive ---"
ls -l "$T/build/sheng-ufs/libShengUfs.a" 2>/dev/null
echo "TREE_LINKS_FIX_DONE"
