#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/gh-push-probe.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1

GW=$(ip route | awk '/^default/ {print $3; exit}')
export HTTP_PROXY="http://$GW:7890" HTTPS_PROXY="http://$GW:7890"
export http_proxy="$HTTP_PROXY" https_proxy="$HTTPS_PROXY"
export GIT_TERMINAL_PROMPT=0
GH="$HOME/.local/bin/gh"
git config --global http.proxy  "$HTTP_PROXY"
git config --global https.proxy "$HTTPS_PROXY"

echo "=== route git through the gh credential helper ==="
"$GH" auth setup-git 2>&1
git config --global --get-regexp 'credential' | head -4

dir="$W/device-repos/UniXNU-chenfeng27-probe"
cd "$dir" || exit 1
echo
echo "=== existing remote ==="
git remote -v
if git remote get-url origin >/dev/null 2>&1; then
  git remote set-url origin https://github.com/AodingGHS/UniXNU-chenfeng27-probe.git
else
  git remote add origin https://github.com/AodingGHS/UniXNU-chenfeng27-probe.git
fi
echo "remote set: $(git remote get-url origin)"
echo
echo "=== push ==="
git push -u origin main 2>&1 | tail -8
echo "push rc=$?"
echo
echo "=== verify ==="
git ls-remote --heads origin 2>&1 | head -3
echo "local  HEAD: $(git rev-parse HEAD)"
echo "remote main: $(git ls-remote origin refs/heads/main | cut -f1)"
echo
echo "=== repository view ==="
"$GH" repo view AodingGHS/UniXNU-chenfeng27-probe --json url,visibility,defaultBranchRef \
  --jq '.url + "  " + .visibility + "  " + .defaultBranchRef.name' 2>&1
echo "GH_PUSH_PROBE_DONE"
