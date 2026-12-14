#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/push-verify.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
GW=$(ip route | awk '/^default/ {print $3; exit}')
export HTTP_PROXY="http://$GW:7890" HTTPS_PROXY="http://$GW:7890"
export GIT_TERMINAL_PROMPT=0
GH="$HOME/.local/bin/gh"

echo "=== remote heads ==="
for r in UniXNU UniXNU-sm8635-common UniXNU-chenfeng27 UniXNU-chenfeng27-probe chenfeng27-workspace; do
  printf '%-26s ' "$r"
  "$GH" api "repos/AodingGHS/$r" --jq '.default_branch' 2>/dev/null | tr -d '\n'
  echo -n "  "
  "$GH" api "repos/AodingGHS/$r/commits?per_page=1" --jq '.[0].sha[0:12] + "  " + .[0].commit.message' 2>/dev/null | head -1
done

echo
echo "=== workspace repo: any binary accidentally staged? ==="
cd "$W"
git ls-files | grep -iE '\.(img|dtb|macho|ko|apk|ipsw|ipa|bin|fd|efi|a|pyc|zip|7z|tgz|tar)(\.gz)?$' | head -20 || echo "  (none)"
echo "workspace file count: $(git ls-files | wc -l)"
echo "workspace repo size on disk: $(du -sh .git | cut -f1)"

echo
echo "=== CI run 49151511685 (target build) result ==="
"$GH" run view 49151511685 -R AodingGHS/UniXNU --json conclusion,status \
  --jq '.status + "  " + (.conclusion // "-")' 2>&1
echo "PUSH_VERIFY_DONE"
