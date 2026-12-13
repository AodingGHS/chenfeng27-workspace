#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/nocorecrypto.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

DEV="$HOME/UniXNU-chenfeng"
export PATH="/opt/unixnu-linux/bin:$PATH"
export UNIXNU_TOOLCHAIN=/opt/unixnu-linux
export UNIXNU_UEFI="$HOME/mu-silicium"
GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"

echo "===== 1. stop using corecrypto from source: entropy_init dispatches through g_crypto_funcs, which is NULL at that point ====="
python3 - "$DEV" <<'PYEOF'
import pathlib, sys
dev = pathlib.Path(sys.argv[1])
f = dev / "configs/chenfeng_defconfig"
s = f.read_text(encoding="utf-8")
s = s.replace("CONFIG_XNU_SOURCE_CORECRYPTO14=y", "# CONFIG_XNU_SOURCE_CORECRYPTO14 is not set")
f.write_text(s, encoding="utf-8")
b = dev / "board.toml"
t = b.read_text(encoding="utf-8")
for entry in ('  "build-corecrypto-14.py",\n', '  "build-corecrypto-14.py --namespace",\n'):
    t = t.replace(entry, '')
b.write_text(t, encoding="utf-8", newline="\n")
print("corecrypto off")
PYEOF
grep -n "CORECRYPTO" "$DEV/configs/chenfeng_defconfig"
sed -n '/^\[kernel\]/,/^\[kernel.prelink\]/p' "$DEV/board.toml"

cd "$HOME/UniXNU" || exit 1
./unixnu defconfig chenfeng_defconfig -D "$DEV" 2>&1 | tail -2
echo "===== 2. kernel $(date) ====="
./unixnu build kernel -D "$DEV" --local-drivers "$HOME/chenfeng-local/drivers" -j 16 2>&1 | tail -12
echo "KERNEL_RC=${PIPESTATUS[0]}"
ls -l "$HOME/UniXNU/out/chenfeng/kernel/kernel.macho" 2>/dev/null
echo "NOCORECRYPTO_DONE $(date)"
