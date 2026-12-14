#!/usr/bin/env bash
# P0-2 step 2: historical build records for the baseline set.
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
O="$W/build-logs/p0-2"
exec >"$O/history.log" 2>&1
echo "read time: $(date -Iseconds)"
echo
echo "############ payload-build16.log ############"
cat "$W/build-logs/payload-build16.log" 2>/dev/null
echo
echo "############ payload-verify.log ############"
cat "$W/build-logs/payload-verify.log" 2>/dev/null
echo
echo "############ uefi-diag-build.log ############"
cat "$W/build-logs/uefi-diag-build.log" 2>/dev/null | head -30
echo
echo "############ diag-build3/4/5 (tail) ############"
for f in diag-build3 diag-build4 diag-build5; do
  echo "--- $f"
  tail -6 "$W/build-logs/$f.log" 2>/dev/null
done
echo
echo "############ STATUS §11/§12 (decoded) ############"
python3 - <<'PY'
import pathlib, re
s = pathlib.Path('/mnt/e/新建文件夹 (2)/STATUS.md').read_text(encoding='utf-8', errors='replace')
for m in re.finditer(r'^## (1[12])\..*$', s, re.M):
    start = m.start()
    nxt = re.search(r'^## ', s[m.end():], re.M)
    end = m.end() + (nxt.start() if nxt else len(s) - m.end())
    print(s[start:end][:2600])
    print('-----')
PY
echo "HISTORY_DONE"
