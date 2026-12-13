#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/post-ufs-checks.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
cd "$W" || exit 1

echo "=== ufs_evidence.py (gap should drop iommus/phys) ==="
python3 -B ios27/ufs_evidence.py 2>&1 | tail -4
echo "exit=${PIPESTATUS[0]}"

echo
echo "=== check_adt_memory.py (reference refreshed; expect exit 0) ==="
python3 -B ios27/check_adt_memory.py 2>&1 | tail -4
echo "exit=${PIPESTATUS[0]}"

echo
echo "=== check_sm8635.py (default iPad profile; expect exit 0) ==="
python3 -B ios27/check_sm8635.py 2>&1 | tail -3
echo "exit=${PIPESTATUS[0]}"

echo
echo "=== check_iphone.py (still expect blocked exit 1) ==="
python3 -B ios27/check_iphone.py 2>&1 | tail -4
echo "exit=${PIPESTATUS[0]}"

echo
echo "=== unit tests (expect 34 OK) ==="
python3 -B -m unittest discover -s ios27 -p 'test_*.py' 2>&1 | tail -3
echo "POST_UFS_CHECKS_DONE"
