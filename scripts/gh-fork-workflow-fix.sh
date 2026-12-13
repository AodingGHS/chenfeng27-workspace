#!/usr/bin/env bash
# macos-26's xcodebuild aborts with NSFileHandleOperationException when `head` closes the pipe,
# and `-e -o pipefail` turns that into a failed Summary step. Read the version without a pipe.
set -eu
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/gh-fork-workflow-fix.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
GW=$(ip route | awk '/^default/ {print $3; exit}')
export HTTP_PROXY="http://$GW:7890" HTTPS_PROXY="http://$GW:7890"
export http_proxy="$HTTP_PROXY" https_proxy="$HTTPS_PROXY"
export GIT_TERMINAL_PROMPT=0
FORK="$HOME/UniXNU-fork"
cd "$FORK" || exit 1
git fetch -q origin main
git reset -q --hard origin/main

python3 - <<'PY'
import pathlib
p = pathlib.Path.home() / 'UniXNU-fork/.github/workflows/macos.yml'
t = p.read_text()
old = '  xcodebuild -version | head -n 1\n'
new = ('  # `xcodebuild -version | head -n 1` aborts with NSFileHandleOperationException on\n'
       '  # macos-26 because head closes the pipe early, and `-e -o pipefail` fails the step.\n'
       '  version="$(xcodebuild -version)"\n'
       '  echo "${version%%$\'\\n\'*}"\n')
if 'version="$(xcodebuild -version)"' in t:
    print('workflow already patched'); raise SystemExit(0)
assert old in t, 'summary pipe line not found'
p.write_text(t.replace(old, new, 1))
print('workflow patched: xcodebuild version read without an early-closing pipe')
PY

sed -n '/^  echo "This workflow only checks/,/^} >>/p' .github/workflows/macos.yml

git add .github/workflows/macos.yml
git commit -q -m "ci: read the Xcode version without a pipe that xcodebuild cannot survive"
git push origin HEAD:main 2>&1 | tail -3
echo "fork main: $(git ls-remote origin refs/heads/main | cut -f1)"
echo "GH_FORK_WORKFLOW_FIX_DONE"
