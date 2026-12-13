#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/derive-check.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
cd "$W" || exit 1
echo "=== real target record vs seeded policy ==="
python3 -B ios27/derive_prelink_policy.py \
  "build-logs/ci-macos/artifacts/unixnu-chenfeng27-logs-1/prelink.log"
echo "exit=$?"
echo
echo "=== synthetic stale record (one extra site) must exit 1 ==="
python3 - "$W/build-logs/ci-macos/artifacts/unixnu-chenfeng27-logs-1/prelink.log" <<'PY'
import pathlib, sys, re
src = pathlib.Path(sys.argv[1])
text = re.sub(r'\x1b\[[0-9;]*m', '', src.read_text(errors='replace'))
marker = '===== native_original_branches: 0 ====='
assert marker in text
text = text.replace(marker,
    'missing\tcom.apple.driver.AppleARMPlatform\t0xfffffe0007ffffc0\t1\n' + marker, 1)
pathlib.Path('/tmp/stale-prelink.log').write_text(text)
print('stale record written')
PY
python3 -B ios27/derive_prelink_policy.py /tmp/stale-prelink.log
echo "exit=$?"
echo
echo "=== synthetic trimmed record (drop one site) must exit 1 ==="
python3 - <<'PY'
import pathlib, re
text = pathlib.Path('/tmp/stale-prelink.log').read_text()
lines = [line for line in text.splitlines()
         if not line.startswith('missing\tcom.apple.driver.AppleARMPlatform\t0xfffffe0007ffffc0\t')]
pathlib.Path('/tmp/trimmed-prelink.log').write_text('\n'.join(lines) + '\n')
print('trimmed record written')
PY
python3 -B ios27/derive_prelink_policy.py /tmp/trimmed-prelink.log
echo "exit=$?"
echo "DERIVE_CHECK_DONE"
