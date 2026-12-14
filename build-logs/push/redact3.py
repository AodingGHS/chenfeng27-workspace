import pathlib
W = pathlib.Path('/mnt/e/新建文件夹 (2)')
SERIAL = '5a3e2d70'
PH = '<device-serial>'
for f in ('build-logs/push/redact2.py', 'build-logs/push/prep.py', 'build-logs/push/security.sh'):
    p = W / f
    if p.is_file():
        t = p.read_text(errors='ignore')
        if SERIAL in t:
            p.write_text(t.replace(SERIAL, PH))
            print('redacted', f)
# final verification over all non-ignored working-tree files
import subprocess
r = subprocess.run(['git', 'grep', '-l', SERIAL], cwd=W, capture_output=True, text=True)
print('working tree files still containing the serial (non-ignored):', r.stdout.split() or 'NONE')
subprocess.run(['git', 'add', '-A'], cwd=W)
print('staged')
