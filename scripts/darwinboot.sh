#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/darwinboot.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890" GIT_TERMINAL_PROMPT=0

cd "$HOME/UniXNU" || exit 1
echo "== init submodule drivers/DarwinBoot =="
timeout 300 git submodule update --init --depth 1 drivers/DarwinBoot 2>&1 | tail -5
echo "== DarwinBoot tree =="
find drivers/DarwinBoot -maxdepth 3 -not -path "*/.git/*" | head -30
echo "== DarwinBoot INF =="
find drivers/DarwinBoot -name "*.inf" | head
sed -n '1,60p' $(find drivers/DarwinBoot -name "*.inf" | head -1) 2>/dev/null
echo "== UniXNUPkg.dec =="
sed -n '1,40p' package/UniXNUPkg/UniXNUPkg.dec 2>/dev/null || find package -name "*.dec" | head
echo "== UniXNULib INF =="
find package -name "UniXNULib.inf" -exec sed -n '1,40p' {} \;
echo "DARWINBOOT_DONE"
