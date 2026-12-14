#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
O="$W/build-logs/p0-4"
S=/home/sx/chenfeng-local/p04diag
exec >"$O/gop-mr3.log" 2>&1
echo "at $(date -Iseconds)"
echo
echo "=== 1) the firmware's GOP provider (build log display modules) ==="
grep -o 'Building \.\.\. [^ ]*\.inf' "$S/mu/Build/BUILDLOG_chenfengPkg.txt" 2>/dev/null | sed 's/.*\///' | sort -u | grep -iE 'Display|Gop|Graphics|Framebuffer|Lcd|Video' | head -20
echo
echo "=== 2) the Ui init fallback after the graphics branch (lines 688-730) ==="
sed -n '688,740p' "$S/package/UniXNUPkg/Library/UniXNULib/Ui.c"
echo
echo "=== 3) how did the MR3 page draw? (stage_memory_review.py + MemoryEdges.inc) ==="
grep -n -i 'Gop\|ConOut\|gST->ConOut\|OutputString\|Video\|Draw' "$W/ios27/MemoryEdges.inc" 2>/dev/null | head -10
grep -n -i 'MemoryEdges\|Print\|Gop\|ConOut\|Video' "$W/ios27/stage_memory_review.py" 2>/dev/null | head -15
echo
echo "=== 4) the MR3 page's drawing call in the staged DarwinBoot ==="
grep -rn 'MR3 CHENFENG\|MemoryEdges\|ConOut\|Gop' "$W/build-logs/sm8635/mr3/Mr3.inc" 2>/dev/null | head -10
echo "GOP_MR3_DONE"
