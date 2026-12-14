#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/private-prep.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
GW=$(ip route | awk '/^default/ {print $3; exit}')
export HTTP_PROXY="http://$GW:7890" HTTPS_PROXY="http://$GW:7890"
export GIT_TERMINAL_PROMPT=0
GH="$HOME/.local/bin/gh"
F="$HOME/UniXNU-fork"

echo "=== fork HEAD ==="
git -C "$F" rev-parse HEAD
git -C "$F" log --oneline -3
echo
echo "=== submodules ==="
cat "$F/.gitmodules" 2>/dev/null | head -20
echo
echo "=== workflow checkout step (submodules?) ==="
grep -n -A 8 'Check out UniXNU' "$F/.github/workflows/macos.yml"
echo
echo "=== private repo exists? ==="
"$GH" repo view AodingGHS/UniXNU-private-build >/dev/null 2>&1 && echo "exists" || echo "does not exist"
echo
echo "=== fork .git size ==="
du -sh "$F/.git" 2>/dev/null
echo "PRIVATE_PREP_DONE"
