#!/usr/bin/env bash
set -eu
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/probe-policy-fix.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
GW=$(ip route | awk '/^default/ {print $3; exit}')
export HTTP_PROXY="http://$GW:7890" HTTPS_PROXY="http://$GW:7890"
export http_proxy="$HTTP_PROXY" https_proxy="$HTTPS_PROXY"
export GIT_TERMINAL_PROMPT=0
cd "$W/device-repos/UniXNU-chenfeng27-probe" || exit 1

python3 - <<'PY'
import pathlib
p = pathlib.Path('board.toml')
t = p.read_text()
block = ('\n["kernel"."prelink"]\n'
         '# The OS profile\'s policy is calibrated for another board; this board ships its own copy,\n'
         '# mounted from package/ at kits/<kit>, and grows as prelink reports sites it lacks.\n'
         '"regression_policy" = "kits/chenfeng27/prelink-regression.json"\n')
if block in t:
    t = t.replace(block, '\n', 1)
# Re-insert after the [kernel] keys, i.e. right before the [firmware] table.
marker = '\n["firmware"]\n'
assert marker in t
t = t.replace(marker, '\n["kernel"."prelink"]\n'
                       '# The OS profile\'s policy is calibrated for another board; this board ships its own\n'
                       '# copy, mounted from package/ at kits/<kit>, and grows as prelink reports sites it lacks.\n'
                       '"regression_policy" = "kits/chenfeng27/prelink-regression.json"\n'
                       + marker, 1)
p.write_text(t)
print('board.toml: [kernel.prelink] moved below the kernel keys')
PY

echo "=== toml sanity via python ==="
python3 - <<'PY'
import tomllib, pathlib
data = tomllib.loads(pathlib.Path('board.toml').read_text())
print('parsed ok')
print('kernel keys      :', sorted(data['kernel']))
print('kernel.prelink   :', data['kernel'].get('prelink'))
print('firmware present :', 'firmware' in data)
PY

sed -n '20,50p' board.toml
git add board.toml
git commit -q -m "probe: keep patch_series under [kernel] and place [kernel.prelink] after it"
git push origin HEAD:main 2>&1 | tail -3
echo "probe main: $(git ls-remote origin refs/heads/main | cut -f1)"
echo "PROBE_POLICY_FIX_DONE"
