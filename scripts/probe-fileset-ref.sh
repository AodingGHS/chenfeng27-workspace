#!/usr/bin/env bash
# The prelink step reads a symbol-bearing RELEASE kernel; build-fileset-release-reference.py produces it.
set -eu
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/probe-fileset-ref.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
GW=$(ip route | awk '/^default/ {print $3; exit}')
export HTTP_PROXY="http://$GW:7890" HTTPS_PROXY="http://$GW:7890"
export http_proxy="$HTTP_PROXY" https_proxy="$HTTPS_PROXY"
export GIT_TERMINAL_PROMPT=0

python3 - "$W/device-repos/UniXNU-chenfeng27-probe/board.toml" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
if 'build-fileset-release-reference.py' in t:
    print('already present'); raise SystemExit(0)
old = '  "build-platform-sleep-stub.py",\n'
new = ('  "build-platform-sleep-stub.py",\n'
       '  # The prelink step reads a symbol-bearing RELEASE kernel for the fileset reference.\n'
       '  "build-fileset-release-reference.py --tree .",\n')
assert old in t
p.write_text(t.replace(old, new, 1))
print('archives updated')
PY

cd "$W/device-repos/UniXNU-chenfeng27-probe"
sed -n '20,40p' board.toml
git add board.toml
git commit -q -m "probe: build the fileset reference kernel before prelink"
git push origin HEAD:main 2>&1 | tail -2
echo "probe main: $(git ls-remote origin refs/heads/main | cut -f1)"
echo "PROBE_FILESET_REF_DONE"
