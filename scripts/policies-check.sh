#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/policies-check.log"
exec >"$LOG" 2>&1
echo "=== shipped policy tree ==="
find /home/sx/UniXNU/scripts/policies -maxdepth 2 | head -20
echo
python3 - <<'PY'
import json, pathlib
base = pathlib.Path('/home/sx/UniXNU/scripts/policies')
for f in sorted(base.glob('*/*/verification.json')):
    d = json.loads(f.read_text())
    print(f'{f.parent.parent.name}/{f.parent.name}: image={d.get("image_sha256","")[:16]} uuid={d.get("volume_uuid")} blocks={d.get("blocks_verified")}')
PY
echo "POLICIES_CHECK_DONE"
