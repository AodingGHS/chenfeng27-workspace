#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/defconfig-archives.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

DEV="$HOME/UniXNU-chenfeng"
F="$DEV/configs/chenfeng_defconfig"
python3 - "$F" <<'PYEOF'
import sys
p = sys.argv[1]
s = open(p, encoding="utf-8").read()
if "CONFIG_XNU_BUILD_ARCHIVES" not in s:
    s = s.replace('CONFIG_XNU_CRYPTO_BOOTSTRAP="prelinked"',
                  'CONFIG_XNU_CRYPTO_BOOTSTRAP="prelinked"\n# Without this the static-library recipes in [kernel] archives never run and the\n# link stops on the missing crypto archive.\nCONFIG_XNU_BUILD_ARCHIVES=y')
    open(p, "w", encoding="utf-8", newline="\n").write(s)
    print("BUILD_ARCHIVES added")
else:
    print("already set")
PYEOF
cat "$F"

echo "== re-select the defconfig so .config picks it up =="
export PATH="/opt/unixnu-linux/bin:$PATH"
export UNIXNU_TOOLCHAIN=/opt/unixnu-linux
GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"
cd "$HOME/UniXNU" || exit 1
./unixnu defconfig chenfeng_defconfig -D "$DEV" 2>&1 | tail -5
grep -c "BUILD_ARCHIVES" "$HOME/UniXNU/out/chenfeng/.config" 2>/dev/null

echo "== build kernel $(date) =="
time ./unixnu build kernel -D "$DEV" -j 16 2>&1 | tail -100
echo "KERNEL_RC=${PIPESTATUS[0]}"
echo "DEFCONFIG_ARCHIVES_DONE $(date)"
