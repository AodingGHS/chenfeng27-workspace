#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/qemu-repo.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890" GIT_TERMINAL_PROMPT=0
cd "$HOME" || exit 1
if [ ! -d UniXNU-qemu ]; then
  timeout 240 git clone --depth 1 https://github.com/xVanTuring/UniXNU-qemu.git UniXNU-qemu 2>&1 | tail -3
fi
cd UniXNU-qemu || exit 1
echo "== files =="
find . -maxdepth 2 -not -path "./.git*" | sort | head -25
echo
echo "== board.toml =="
cat board.toml 2>/dev/null | head -80
echo
echo "== defconfig crypto lines =="
grep -n -i "crypto\|random\|entropy\|DISPLAY\|VIRTIO" configs/*.config 2>/dev/null | head -25
echo "QEMU_REPO_DONE"
