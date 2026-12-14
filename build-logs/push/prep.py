#!/usr/bin/env python3
"""Push prep: gitignore the host-test binaries / dist bundles, redact the device serial
in every file that will be committed, then report what is staged."""
import pathlib
import subprocess

W = pathlib.Path('/mnt/e/新建文件夹 (2)')
SERIAL = '<device-serial>'
PLACEHOLDER = '<device-serial>'

def run(args, **kw):
    return subprocess.run(args, cwd=W, capture_output=True, text=True, **kw)

# ---- 1) .gitignore additions ----
gi = W / '.gitignore'
t = gi.read_text()
add = '''
# Host-side test binaries (rebuilt by the scripts; never committed).
host_replay
test_format
test_format2
page_host_test
abi_probe_v1
abi_probe_v2
vol-test
menu-test
# Generated distribution bundles / audit dumps.
/dist/
'''
if '# Host-side test binaries' not in t:
    gi.write_text(t.rstrip() + '\n' + add)
    print('gitignore: host binaries + dist added')

# ---- 2) collect the files that will be committed (respecting .gitignore) ----
st = run(['git', 'status', '--porcelain', '--untracked-files=all']).stdout.splitlines()
files = []
for line in st:
    if len(line) < 4:
        continue
    code, path = line[:2], line[3:]
    if ' -> ' in path:
        path = path.split(' -> ')[-1]
    files.append(path)

# ignored files must not be touched
ignored = set()
chk = run(['git', 'check-ignore', '--stdin'], input='\n'.join(files))
for line in chk.stdout.splitlines():
    ignored.add(line.strip())

redacted = []
for f in files:
    if f in ignored:
        continue
    p = W / f
    if not p.is_file():
        continue
    try:
        txt = p.read_text(errors='ignore')
    except Exception:
        continue
    if SERIAL in txt:
        p.write_text(txt.replace(SERIAL, PLACEHOLDER))
        redacted.append(f)

print(f'\nredacted {len(redacted)} files:')
for f in redacted[:30]:
    print('  ', f)
print(f'(ignored/excluded: {len(ignored)} paths)')
