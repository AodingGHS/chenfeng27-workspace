#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/bzero-patch.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

F="$HOME/UniXNU/out/chenfeng/tree/.cache/xnu-work/osfmk/arm64/bzero.s"
python3 - "$F" <<'PYEOF'
import sys
p = sys.argv[1]
s = open(p, encoding="utf-8").read()
if "CHENFENG_NO_ZVA" in s:
    print("already patched")
    raise SystemExit(0)
old = "0:  dc      zva,     x3       // zero cacheline\n"
new = ("0:  // CHENFENG_NO_ZVA: 'dc zva' faults with a level-3 permission fault on this\n"
       "    // pmap/QEMU combination, so zero the cacheline with stores instead.\n"
       "    stp     x1,      x1, [x3]\n"
       "    stp     x1,      x1, [x3, #16]\n"
       "    stp     x1,      x1, [x3, #32]\n"
       "    stp     x1,      x1, [x3, #48]\n")
if old not in s:
    raise SystemExit("bzero zva line not found")
s = s.replace(old, new, 1)
open(p, "w", encoding="utf-8", newline="\n").write(s)
print("bzero zva -> stores")
PYEOF
grep -n -A5 "CHENFENG_NO_ZVA" "$F" | head -12

export PATH="/opt/unixnu-linux/bin:$PATH"
export UNIXNU_TOOLCHAIN=/opt/unixnu-linux
export UNIXNU_UEFI="$HOME/mu-silicium"
GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"
cd "$HOME/UniXNU" || exit 1
echo "== rebuild kernel $(date) =="
./unixnu build kernel -D "$HOME/UniXNU-chenfeng" --local-drivers "$HOME/chenfeng-local/drivers" -j 16 2>&1 | tail -8
echo "KERNEL_RC=${PIPESTATUS[0]}"
ls -l "$HOME/UniXNU/out/chenfeng/kernel/kernel.macho" 2>/dev/null
cp "$HOME/UniXNU/out/chenfeng/kernel/kernel.macho" "$HOME/qemu-esp/EFI/UniXNU/Payloads/kernel.macho" 2>/dev/null && echo "ESP updated"
echo "BZERO_PATCH_DONE $(date)"
