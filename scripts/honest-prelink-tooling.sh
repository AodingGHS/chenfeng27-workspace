#!/usr/bin/env bash
# Give the target repository the same prelink tooling the probe proved: a logging wrapper and a
# board-owned regression policy, seeded with the sites measured on the probe kernel.
set -eu
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/honest-prelink-tooling.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
GW=$(ip route | awk '/^default/ {print $3; exit}')
export HTTP_PROXY="http://$GW:7890" HTTPS_PROXY="http://$GW:7890"
export http_proxy="$HTTP_PROXY" https_proxy="$HTTPS_PROXY"
export GIT_TERMINAL_PROMPT=0
SRC="$W/device-repos/UniXNU-chenfeng27-probe"
DST="$W/device-repos/UniXNU-chenfeng27"
cd "$DST" || exit 1

mkdir -p package
cp -f "$SRC/scripts/prelink-logged.py" scripts/prelink-logged.py
chmod +x scripts/prelink-logged.py
python3 -m py_compile scripts/prelink-logged.py && echo 'prelink-logged.py compiles'

cp -f "$SRC/package/prelink-regression.json" package/prelink-regression.json
python3 - <<'PY'
import json, pathlib
p = pathlib.Path('package/prelink-regression.json')
policy = json.loads(p.read_text())
policy['description'] = (
    "chenfeng27 target board (real SM8635 hardware description, arm64e). Seeded with the sites the "
    "diagnostic probe kernel recorded on the same XNU/config, then reconciled with this board's own "
    "prelink record. required_original_branches is empty because this kernel retains none of the "
    "profile's Apple branch relocations. Re-derive both lists before any release: they are "
    "kernel-layout specific and this list is not an admissions result.")
p.write_text(json.dumps(policy, indent=2) + '\n')
print('policy seeded:', len(policy['missing']), 'missing owners,', len(policy['stubbed']), 'stubbed owners')
PY

python3 - <<'PY'
import pathlib
p = pathlib.Path('board.toml')
t = p.read_text()
if 'prelink-logged.py' in t:
    print('board already points at the logging tool')
else:
    marker = '\n["firmware"]\n'
    assert marker in t
    block = ('\n["kernel"."prelink"]\n'
             '# The prelink step writes a record next to its output; the wrapper prints it, so this\n'
             '# board can reconcile its policy in one pass instead of one site per run.\n'
             '"tool" = "scripts/prelink-logged.py"\n'
             '# Board-owned regression policy: the profile one is calibrated for another board.\n'
             '"regression_policy" = "kits/chenfeng27/prelink-regression.json"\n')
    t = t.replace(marker, block + marker, 1)
    p.write_text(t)
    print('board.toml: [kernel.prelink] tool + regression_policy added')
PY

python3 - <<'PY'
import tomllib, pathlib
d = tomllib.loads(pathlib.Path('board.toml').read_text())
print('kernel.prelink:', d['kernel']['prelink'])
PY

git add -A
git commit -q -m "chenfeng27: adopt the logging prelink tool and a board-owned regression policy"
git push origin HEAD:main 2>&1 | tail -2
echo "device main: $(git ls-remote origin refs/heads/main | cut -f1)"
echo "HONEST_PRELINK_TOOLING_DONE"
