#!/usr/bin/env bash
# Publish the local SM8635 shared support so CI can fetch it, then pin it in the device repository.
set -eu
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/publish-sm8635.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
GW=$(ip route | awk '/^default/ {print $3; exit}')
export HTTP_PROXY="http://$GW:7890" HTTPS_PROXY="http://$GW:7890"
export http_proxy="$HTTP_PROXY" https_proxy="$HTTPS_PROXY"
export GIT_TERMINAL_PROMPT=0
GH="$HOME/.local/bin/gh"
SOC="$W/device-repos/UniXNU-sm8635-common"
cd "$SOC" || exit 1

echo "=== contents ==="
find . -type f -not -path './.git/*' | sort

cat > .gitignore <<'GI'
out/
*.log
__pycache__/
*.pyc
GI

if [ ! -d .git ]; then
  git init -q -b main .
fi
git config user.name "chenfeng27 scaffold"
git config user.email "scaffold@chenfeng27.local"
git add -A
if git diff --cached --quiet; then
  echo "nothing to commit"
else
  git commit -q -m "sm8635: shared support from the chenfeng stock FDT (hardware description only)"
fi
SHA=$(git rev-parse HEAD)
echo "local commit: $SHA"

echo "=== create the GitHub repository ==="
if "$GH" repo view AodingGHS/UniXNU-sm8635-common >/dev/null 2>&1; then
  echo "repository already exists"
else
  "$GH" repo create UniXNU-sm8635-common --public --source "$SOC" --remote origin --push \
    --description "Shared Qualcomm SM8635 (cliffs) support derived from the chenfeng stock FDT" 2>&1 | tail -4
fi
if ! git remote get-url origin >/dev/null 2>&1; then
  git remote add origin https://github.com/AodingGHS/UniXNU-sm8635-common.git
fi
git push -u origin main 2>&1 | tail -3
echo "remote main: $(git ls-remote origin refs/heads/main | cut -f1)"

echo
echo "=== pin it in the device repository ==="
cd "$W/device-repos/UniXNU-chenfeng27" || exit 1
python3 - "$SHA" <<'PY'
import pathlib, sys
sha = sys.argv[1]
p = pathlib.Path('feeds.toml')
t = p.read_text()
t = t.replace('git = "https://github.com/WaLymT/UniXNU-sm8635-common.git"',
              'git = "https://github.com/AodingGHS/UniXNU-sm8635-common.git"')
t = t.replace('''# The SM8635 shared support lives under its author's account, not the UniXNU
# organisation: https://github.com/WaLymT/UniXNU-sm8635-common (checked 2026-12-13).''',
              '''# The SM8635 shared support is this workspace's own hardware description, taken from
# the chenfeng stock FDT (see its README). WaLymT/UniXNU-sm8635-common remains the
# reference for GPU/GMU work; this pin is the one CI builds.''')
old_commit = [line for line in t.splitlines() if line.startswith('commit = ')]
if old_commit:
    t = t.replace(old_commit[0], f'commit = "{sha}"')
p.write_text(t)
print('feeds.toml repinned')
PY
cat feeds.toml
git add feeds.toml
git commit -q -m "chenfeng27: pin the published SM8635 hardware description"
git push origin HEAD:main 2>&1 | tail -2
echo "device main: $(git ls-remote origin refs/heads/main | cut -f1)"
echo "PUBLISH_SM8635_DONE"
