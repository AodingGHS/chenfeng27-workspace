#!/usr/bin/env bash
# Re-indent the inserted lines to the Summary block's own indentation and validate the YAML
# before pushing again.
set -eu
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/gh-fork-workflow-fix2.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
GW=$(ip route | awk '/^default/ {print $3; exit}')
export HTTP_PROXY="http://$GW:7890" HTTPS_PROXY="http://$GW:7890"
export http_proxy="$HTTP_PROXY" https_proxy="$HTTPS_PROXY"
export GIT_TERMINAL_PROMPT=0
cd "$HOME/UniXNU-fork" || exit 1
git fetch -q origin main
git reset -q --hard origin/main

python3 - <<'PY'
import pathlib, re
p = pathlib.Path.home() / 'UniXNU-fork/.github/workflows/macos.yml'
t = p.read_text()
broken = ('            # `xcodebuild -version | head -n 1` aborts with NSFileHandleOperationException on\n'
          '  # macos-26 because head closes the pipe early, and `-e -o pipefail` fails the step.\n'
          '  version="$(xcodebuild -version)"\n'
          '  echo "${version%%$\'\\n\'*}"\n')
fixed = ('            # `xcodebuild -version | head -n 1` aborts with NSFileHandleOperationException on\n'
         '            # macos-26 because head closes the pipe early, and `-e -o pipefail` fails the step.\n'
         '            version="$(xcodebuild -version)"\n'
         '            echo "${version%%$\'\\n\'*}"\n')
if broken in t:
    t = t.replace(broken, fixed, 1)
    p.write_text(t)
    print('re-indented the patched lines')
else:
    print('pattern not found; leaving the file as is')
PY

python3 - <<'PY'
import pathlib, yaml
p = pathlib.Path.home() / 'UniXNU-fork/.github/workflows/macos.yml'
data = yaml.safe_load(p.read_text())
print('yaml ok, jobs:', list(data.get('jobs', {})))
steps = data['jobs']['build']['steps']
print('steps:', len(steps))
for step in steps:
    if step.get('name') == 'Summary':
        block = step.get('run', '')
        tail = [line for line in block.splitlines() if 'xcodebuild' in line or 'version=' in line or 'echo "${version' in line]
        print('summary tail lines:', tail)
PY

git add .github/workflows/macos.yml
git commit -q -m "ci: re-indent the Xcode version read so the workflow stays valid YAML"
git push origin HEAD:main 2>&1 | tail -3
echo "fork main: $(git ls-remote origin refs/heads/main | cut -f1)"
echo "GH_FORK_WORKFLOW_FIX2_DONE"
