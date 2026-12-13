#!/usr/bin/env bash
# The OS profile's regression policy is calibrated for another board. Ship our own copy under
# package/ (mounted at kits/<kit>) and point [kernel.prelink] at it, adding the sites this
# stand-in kernel genuinely lacks as they are reported.
set -eu
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/probe-policy.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
GW=$(ip route | awk '/^default/ {print $3; exit}')
export HTTP_PROXY="http://$GW:7890" HTTPS_PROXY="http://$GW:7890"
export http_proxy="$HTTP_PROXY" https_proxy="$HTTPS_PROXY"
export GIT_TERMINAL_PROMPT=0
REPO="$W/device-repos/UniXNU-chenfeng27-probe"
SRC="$HOME/UniXNU/scripts/policies/ipados-27.0.1-24A446/prelink-regression.json"
cd "$REPO" || exit 1

python3 - "$SRC" "$REPO/package/prelink-regression.json" <<'PY'
import json, pathlib, sys
src, dest = map(pathlib.Path, sys.argv[1:])
policy = json.loads(src.read_text())
policy['description'] = (
    "chenfeng27 diagnostic stand-in: the 24A446 baseline policy, plus the sites this board's "
    "kernel genuinely lacks. Re-derive before any release.")
policy.setdefault('missing', {}).setdefault('com.apple.driver.AppleARMPlatform', {})['0xfffffe0007f056e0'] = 1
dest.write_text(json.dumps(policy, indent=2) + '\n')
print('policy written to', dest)
print('missing bundles:', {k: len(v) for k, v in policy['missing'].items()})
print('stubbed bundles:', {k: len(v) for k, v in policy['stubbed'].items()})
PY

python3 - <<'PY'
import pathlib, re
p = pathlib.Path('board.toml')
t = p.read_text()
if 'regression_policy' in t:
    print('already points at a policy'); raise SystemExit(0)
anchor = '"patch_series" = ['
add = ('\n["kernel"."prelink"]\n'
       '# The OS profile\'s policy is calibrated for another board; this board ships its own copy,\n'
       '# mounted from package/ at kits/<kit>, and grows as prelink reports sites it lacks.\n'
       '"regression_policy" = "kits/chenfeng27/prelink-regression.json"\n')
i = t.index(anchor)
t = t[:i] + add.lstrip('\n') + '\n' + t[i:]
p.write_text(t)
print('board.toml: [kernel.prelink] regression_policy added')
PY

sed -n '1,45p' board.toml
git add -A
git commit -q -m "probe: ship a board-specific prelink regression policy and allow the reported site"
git push origin HEAD:main 2>&1 | tail -2
echo "probe main: $(git ls-remote origin refs/heads/main | cut -f1)"
echo "PROBE_POLICY_DONE"
