#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/entropy-include2.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

F="$HOME/UniXNU/out/chenfeng/tree/.cache/xnu-work/osfmk/prng/entropy.c"
python3 - "$F" <<'PYEOF'
import sys
p = sys.argv[1]
s = open(p, encoding="utf-8").read()
if "crypto_internal.h" in s:
    print("already uses crypto_internal.h")
else:
    s = s.replace("#include <libkern/crypto/register_crypto.h>",
                  "#include <libkern/crypto/crypto_internal.h>", 1)
    open(p, "w", encoding="utf-8", newline="\n").write(s)
    print("switched to crypto_internal.h")
PYEOF
grep -n "crypto_internal.h" "$F" | head -3

export PATH="/opt/unixnu-linux/bin:$PATH"
export UNIXNU_TOOLCHAIN=/opt/unixnu-linux
export UNIXNU_UEFI="$HOME/mu-silicium"
GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"
cd "$HOME/UniXNU" || exit 1
echo "=== rebuild $(date) ==="
./unixnu build kernel -D "$HOME/UniXNU-chenfeng" --local-drivers "$HOME/chenfeng-local/drivers" -j 16 > /tmp/cf-entropy3.log 2>&1
echo "rc=$?"
grep -n "error:" /tmp/cf-entropy3.log | head -5
tail -4 /tmp/cf-entropy3.log
ls -l "$HOME/UniXNU/out/chenfeng/kernel/kernel.macho" 2>/dev/null
cp -f "$HOME/UniXNU/out/chenfeng/kernel/kernel.macho" "$HOME/qemu-esp/EFI/UniXNU/Payloads/kernel.macho" 2>/dev/null && echo "ESP updated"
echo "ENTROPY_INCLUDE2_DONE $(date)"
