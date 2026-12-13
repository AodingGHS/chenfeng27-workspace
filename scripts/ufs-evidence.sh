#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/ufs-evidence.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
cd "$W" || exit 1
python3 -B ios27/ufs_evidence.py
echo "exit=$?"
echo
echo "=== report head ==="
python3 -c "
import json
d = json.load(open('build-logs/sm8635/ufs-enable/merged-ufs.json'))
print(json.dumps(d['gap'], indent=2))
print('ufshc reg:', d['ufshc'].get('reg'))
print('ufshc interrupts:', d['ufshc'].get('interrupts'))
"
echo "UFS_EVIDENCE_DONE"
