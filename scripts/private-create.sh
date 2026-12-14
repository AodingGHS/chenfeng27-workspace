#!/usr/bin/env bash
set -eu
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/private-create.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
GW=$(ip route | awk '/^default/ {print $3; exit}')
export HTTP_PROXY="http://$GW:7890" HTTPS_PROXY="http://$GW:7890"
export http_proxy="$HTTP_PROXY" https_proxy="$HTTPS_PROXY"
export GIT_TERMINAL_PROMPT=0
GH="$HOME/.local/bin/gh"
F="$HOME/UniXNU-fork"
NAME="AodingGHS/UniXNU-private-build"

echo "=== create the private repository (if needed) ==="
if "$GH" repo view "$NAME" >/dev/null 2>&1; then
  echo "already exists"
else
  "$GH" repo create UniXNU-private-build --private --description \
    "Private build mirror of the UniXNU fork used only to retrieve the built kernel for local validation" 2>&1 | tail -2
fi

echo
echo "=== push the fork HEAD ==="
cd "$F"
git remote remove private-build 2>/dev/null || true
git remote add private-build "https://github.com/$NAME.git"
git push -u private-build HEAD:main 2>&1 | tail -3
echo "private main: $(git ls-remote private-build refs/heads/main | cut -f1)"

echo
echo "=== verify the public repo is untouched ==="
echo "public main: $(git ls-remote origin refs/heads/main | cut -f1)"
echo "PRIVATE_CREATE_DONE"
