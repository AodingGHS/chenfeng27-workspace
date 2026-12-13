#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/entropy-include.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

F="$HOME/UniXNU/out/chenfeng/tree/.cache/xnu-work/osfmk/prng/entropy.c"
echo "== first includes =="
grep -n "^#include" "$F" | head -8

python3 - "$F" <<'PYEOF'
import sys
p = sys.argv[1]
s = open(p, encoding="utf-8").read()
if "register_crypto.h" in s:
    print("include already present")
else:
    lines = s.splitlines(keepends=True)
    for index, line in enumerate(lines):
        if line.startswith("#include"):
            lines.insert(index, "#include <libkern/crypto/register_crypto.h>\n")
            break
    else:
        raise SystemExit("no include line found")
    open(p, "w", encoding="utf-8", newline="\n").write("".join(lines))
    print("include inserted at the first #include")
PYEOF
grep -n "register_crypto.h" "$F" | head -3

export PATH="/opt/unixnu-linux/bin:$PATH"
export UNIXNU_TOOLCHAIN=/opt/unixnu-linux
export UNIXNU_UEFI="$HOME/mu-silicium"
GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"
cd "$HOME/UniXNU" || exit 1
echo "=== rebuild $(date) ==="
./unixnu build kernel -D "$HOME/UniXNU-chenfeng" --local-drivers "$HOME/chenfeng-local/drivers" -j 16 > /tmp/cf-entropy2.log 2>&1
echo "rc=$?"
grep -n "error:" /tmp/cf-entropy2.log | head -5
tail -4 /tmp/cf-entropy2.log
ls -l "$HOME/UniXNU/out/chenfeng/kernel/kernel.macho" 2>/dev/null
cp -f "$HOME/UniXNU/out/chenfeng/kernel/kernel.macho" "$HOME/qemu-esp/EFI/UniXNU/Payloads/kernel.macho" 2>/dev/null && echo "ESP updated"
echo "ENTROPY_INCLUDE_DONE $(date)"
