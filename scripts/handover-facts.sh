#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/handover-facts.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
GW=$(ip route | awk '/^default/ {print $3; exit}')
export HTTP_PROXY="http://$GW:7890" HTTPS_PROXY="http://$GW:7890"
GH="$HOME/.local/bin/gh"
for r in UniXNU-chenfeng27-probe UniXNU-chenfeng27; do
  echo "=== $r ==="
  git -C "$W/device-repos/$r" log --oneline | head -12
  echo "local HEAD : $(git -C "$W/device-repos/$r" rev-parse HEAD)"
  echo "remote HEAD: $(git -C "$W/device-repos/$r" ls-remote origin refs/heads/main | cut -f1)"
  echo "files:"; git -C "$W/device-repos/$r" ls-files | sed 's/^/  /'
  echo
done
echo "=== fork ==="
git -C "$HOME/UniXNU-fork" log --oneline -5
echo "fork remote main: $(git -C "$HOME/UniXNU-fork" ls-remote origin refs/heads/main | cut -f1)"
echo
echo "=== latest runs ==="
"$GH" run list -R AodingGHS/UniXNU --limit 3 --json databaseId,conclusion,displayTitle \
  --jq '.[] | "\(.databaseId)  \(.conclusion // "-")  \(.displayTitle)"'
echo "=== artifacts of the green run ==="
"$GH" api repos/AodingGHS/UniXNU/actions/runs/49105579917/artifacts \
  --jq '.artifacts[] | "\(.name)  \(.size_in_bytes) bytes"'
echo "HANDOVER_FACTS_DONE"
