#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/trustcache-amfi-patch.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

F="$HOME/UniXNU/out/chenfeng/tree/.cache/xnu-work/bsd/kern/kern_trustcache.c"
python3 - "$F" <<'PYEOF'
import sys
p = sys.argv[1]
s = open(p, encoding="utf-8").read()
if "CHENFENG_NO_AMFI_TRUSTCACHE" in s:
    print("already patched")
    raise SystemExit(0)
old = """	/* AMFI interface needs to be available */
	if (amfi == NULL) {
		panic("amfi interface not available");
	} else if (amfi->TrustCache.version < 2) {"""
new = """	/* AMFI interface needs to be available */
	if (amfi == NULL) {
		/* CHENFENG_NO_AMFI_TRUSTCACHE: in this boot order AMFI registers its
		 * interface after this initialiser runs. Skip the trust cache runtime
		 * instead of halting the kernel; enforcement is simply absent. */
		printf("trust_cache_runtime_init: no AMFI interface yet; trust cache disabled\\n");
		return;
	} else if (amfi->TrustCache.version < 2) {"""
if old not in s:
    raise SystemExit("anchor not found")
open(p, "w", encoding="utf-8", newline="\n").write(s.replace(old, new, 1))
print("kern_trustcache.c patched")
PYEOF
grep -n -A6 "CHENFENG_NO_AMFI_TRUSTCACHE" "$F" | head -10

export PATH="/opt/unixnu-linux/bin:$PATH"
export UNIXNU_TOOLCHAIN=/opt/unixnu-linux
export UNIXNU_UEFI="$HOME/mu-silicium"
GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"
DEV="$HOME/UniXNU-chenfeng"
cd "$HOME/UniXNU" || exit 1
echo "=== kernel $(date) ==="
./unixnu build kernel -D "$DEV" --local-drivers "$HOME/chenfeng-local/drivers" -j 16 > /tmp/cf-tcp.log 2>&1
echo "kernel rc=$?"
tail -2 /tmp/cf-tcp.log
echo "=== payload $(date) ==="
./unixnu build payload -D "$DEV" --uefi "$HOME/mu-silicium" -j 16 > /tmp/cf-tcp-pay.log 2>&1
echo "payload rc=$?"
PL="$HOME/UniXNU/out/chenfeng/payload/payload.img"
ESP="$HOME/qemu-esp"
rm -f /tmp/tcp-k.macho
MTOOLS_SKIP_CHECK=1 mcopy -i "$PL" ::/EFI/UniXNU/Payloads/kernel.macho /tmp/tcp-k.macho 2>/dev/null
cp -f /tmp/tcp-k.macho "$ESP/EFI/UniXNU/Payloads/kernel.macho"
echo "TRUSTCACHE_AMFI_PATCH_DONE $(date)"
