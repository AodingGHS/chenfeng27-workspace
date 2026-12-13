#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/kstack-patch.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

TREE="$HOME/UniXNU/out/chenfeng/tree/.cache/xnu-work"
cd "$TREE" || exit 1
F="osfmk/mach/arm/vm_param.h"
grep -n "KERNEL_STACK_SIZE" "$F" | head -5

python3 - "$F" <<'PYEOF'
import sys
p = sys.argv[1]
s = open(p, encoding="utf-8").read()
old = "# define KERNEL_STACK_SIZE      (4*4*4096)"
new = "/* CHENFENG_KSTACK: the prelinked iPad kext world zeroes more than the\n" \
      " * default 16-page kernel stack during early boot; give it 32 pages. */\n" \
      "# define KERNEL_STACK_SIZE      (8*4*4096)"
if "CHENFENG_KSTACK" in s:
    print("already patched")
elif old in s:
    open(p, "w", encoding="utf-8", newline="\n").write(s.replace(old, new, 1))
    print("KERNEL_STACK_SIZE -> 32 pages")
else:
    raise SystemExit("anchor not found")
PYEOF
grep -n -A2 "CHENFENG_KSTACK" "$F" | head -6

echo "== capture as a second repo patch =="
git diff -- osfmk/mach/arm/vm_param.h > "$HOME/UniXNU/patches/xnu/zzzz-chenfeng-kstack.patch"
wc -l "$HOME/UniXNU/patches/xnu/zzzz-chenfeng-kstack.patch"
git checkout -- "$F" 2>/dev/null

export PATH="/opt/unixnu-linux/bin:$PATH"
export UNIXNU_TOOLCHAIN=/opt/unixnu-linux
export UNIXNU_UEFI="$HOME/mu-silicium"
GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"
export CHENFENG_PMGR_FULL=1
cd "$HOME/UniXNU" || exit 1
echo "=== rebuild with the bigger stack $(date) ==="
./unixnu build kernel -D "$HOME/UniXNU-chenfeng" --local-drivers "$HOME/chenfeng-local/drivers" -j 16 > /tmp/kstack.log 2>&1
echo "kernel rc=$?"
grep -n "error:\|patch failed" /tmp/kstack.log | head -3
tail -3 /tmp/kstack.log
echo "KSTACK_PATCH_DONE $(date)"
