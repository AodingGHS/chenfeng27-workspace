#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/sheng-repo.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890" GIT_TERMINAL_PROMPT=0
cd "$HOME" || exit 1
if [ ! -d UniXNU-sheng ]; then
  timeout 240 git clone --depth 1 https://github.com/UniXNU/UniXNU-sheng.git UniXNU-sheng 2>&1 | tail -3
fi
cd UniXNU-sheng || exit 1
echo "== tree =="
find . -maxdepth 2 -not -path "./.git*" | sort | head -30
echo
echo "== display / gop scripts =="
grep -rln "gop-framebuffer\|GopFramebuffer\|NativeMobileDisplay" . 2>/dev/null | head -10
echo
echo "== board.toml kernel archives =="
sed -n '/^\[kernel\]/,/^\[kernel\./p' board.toml 2>/dev/null | head -40
echo "SHENG_REPO_DONE"
