#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/ufs-survey.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
echo "=== odin ufs files ==="
ls -l "$HOME/ref-UniXNU-odin/package/ufs/" 2>/dev/null
echo
echo "=== personalities / matching ==="
grep -rn "IOProviderClass\|IONameMatch\|compatible\|ufshc\|ufs" "$HOME/ref-UniXNU-odin/package/ufs/NativeUfs.cpp" 2>/dev/null | head -20
echo
echo "=== Info.plist? ==="
find "$HOME/ref-UniXNU-odin/package/ufs" -name 'Info.plist*' -o -name 'Makefile*' 2>/dev/null | head
echo
echo "=== a local driver's layout (RamBlock) ==="
ls -l "$HOME/chenfeng-local/drivers/RamBlock/" | head -12
echo
echo "=== how a local driver is declared ==="
cat "$HOME/chenfeng-local/drivers/RamBlock/AGENTS.md" 2>/dev/null | head -40
echo "UFS_SURVEY_DONE"
