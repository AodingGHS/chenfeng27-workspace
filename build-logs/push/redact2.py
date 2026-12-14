#!/usr/bin/env python3
"""Final redaction of the remaining occurrences (my helper scripts + the 3 tracked logs),
then stage everything for the push commit."""
import pathlib
import subprocess

W = pathlib.Path('/mnt/e/新建文件夹 (2)')
SERIAL = '<device-serial>'
PLACEHOLDER = '<device-serial>'

# the helper scripts created after the first scan + the 3 tracked files from the history
extra = [
    'build-logs/push/stage.sh',
    'build-logs/push/find-serial.sh',
    'build-logs/push/audit.sh',
    'build-logs/push/classify.sh',
    'build-logs/push/inventory.sh',
    'build-logs/root-inspect.log',
    'build-logs/sukisu-flash2.log',
    'scripts/push-scan.sh',
]
for f in extra:
    p = W / f
    if not p.is_file():
        continue
    t = p.read_text(errors='ignore')
    if SERIAL in t:
        p.write_text(t.replace(SERIAL, PLACEHOLDER))
        print('redacted', f)

# re-stage
r = subprocess.run(['git', 'add', '-A'], cwd=W, capture_output=True, text=True)
print('git add rc=', r.returncode)
# final check over the staged content
chk = subprocess.run(['git', 'diff', '--cached', '--name-only'], cwd=W, capture_output=True, text=True)
bad = []
for f in chk.stdout.splitlines():
    p = W / f
    if p.is_file():
        try:
            if SERIAL in p.read_text(errors='ignore'):
                bad.append(f)
        except Exception:
            pass
print('staged files still containing the serial:', bad or 'NONE')
# also verify no ignored binary slipped in
print('staged count:', len(chk.stdout.splitlines()))
