#!/usr/bin/env bash
# Create both GitHub repositories under the authenticated account and push the local commits.
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/gh-create-push.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1

GW=$(ip route | awk '/^default/ {print $3; exit}')
export HTTP_PROXY="http://$GW:7890" HTTPS_PROXY="http://$GW:7890"
export http_proxy="$HTTP_PROXY" https_proxy="$HTTPS_PROXY"
export GIT_TERMINAL_PROMPT=0
GH="$HOME/.local/bin/gh"
git config --global http.proxy  "$HTTP_PROXY"
git config --global https.proxy "$HTTPS_PROXY"

echo "=== whoami ==="
"$GH" api user --jq .login 2>&1

create_and_push() {
  local name="$1" dir="$2" desc="$3"
  echo
  echo "=== $name ==="
  cd "$dir" || return 1
  # gh stores its token for git through the credential helper it configured at login.
  if "$GH" repo view "$name" >/dev/null 2>&1; then
    echo "repository already exists, pushing"
  else
    "$GH" repo create "$name" --public --source "$dir" --remote origin --push \
      --description "$desc" 2>&1 | tail -5
    echo "create rc=$?"
  fi
  git remote -v | head -2
  git push -u origin main 2>&1 | tail -6
  echo "push rc=$?"
  echo "--- remote heads ---"
  git ls-remote --heads origin 2>&1 | head -3
  echo "--- local vs remote commit ---"
  git rev-parse HEAD
  git ls-remote origin refs/heads/main | cut -f1
}

create_and_push UniXNU-chenfeng27-probe "$W/device-repos/UniXNU-chenfeng27-probe" \
  "chenfeng (SM8635) iOS 27.0.1 arm64e device-repository skeleton, diagnostic SM8550 SoC"
create_and_push UniXNU-chenfeng27 "$W/device-repos/UniXNU-chenfeng27" \
  "chenfeng (SM8635) iOS 27.0.1 arm64e device-repository skeleton"

echo
echo "=== repository URLs ==="
"$GH" repo view AodingGHS/UniXNU-chenfeng27-probe --json url,defaultBranchRef --jq '.url + "  " + .defaultBranchRef.name' 2>&1
"$GH" repo view AodingGHS/UniXNU-chenfeng27 --json url,defaultBranchRef --jq '.url + "  " + .defaultBranchRef.name' 2>&1
echo "GH_CREATE_PUSH_DONE"
