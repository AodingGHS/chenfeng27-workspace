#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/trustcache-amfi-patch2.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

F="$HOME/UniXNU/out/chenfeng/tree/.cache/xnu-work/bsd/kern/kern_trustcache.c"
python3 - "$F" <<'PYEOF'
import sys
p = sys.argv[1]
s = open(p, encoding="utf-8").read()
old = """	/* AMFI interface needs to be available */
	if (amfi == NULL) {
		panic("amfi interface not available");
	} else if (amfi->TrustCache.version < 2) {"""
new = """	/* AMFI interface needs to be available */
	if (amfi == NULL) {
		/* CHENFENG_NO_AMFI_TRUSTCACHE: AMFI registers after these
		 * initialisers in this boot order; skip instead of halting. */
		printf("trust_cache: no AMFI interface yet; trust cache disabled\\n");
		return;
	} else if (amfi->TrustCache.version < 2) {"""
count = s.count(old)
if count == 0:
    print("no remaining sites")
else:
    s = s.replace(old, new)
    open(p, "w", encoding="utf-8", newline="\n").write(s)
    print(f"patched {count} remaining site(s)")
PYEOF
grep -c "CHENFENG_NO_AMFI_TRUSTCACHE" "$F"

export PATH="/opt/unixnu-linux/bin:$PATH"
export UNIXNU_TOOLCHAIN=/opt/unixnu-linux
export UNIXNU_UEFI="$HOME/mu-silicium"
GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"
DEV="$HOME/UniXNU-chenfeng"
cd "$HOME/UniXNU" || exit 1
echo "=== kernel $(date) ==="
./unixnu build kernel -D "$DEV" --local-drivers "$HOME/chenfeng-local/drivers" -j 16 > /tmp/cf-tcp2.log 2>&1
echo "kernel rc=$?"
grep -n "error:" /tmp/cf-tcp2.log | head -5
tail -2 /tmp/cf-tcp2.log
PL="$HOME/UniXNU/out/chenfeng/payload/payload.img"
if [ -f "$HOME/UniXNU/out/chenfeng/kernel/kernel.macho" ]; then
  echo "=== payload $(date) ==="
  ./unixnu build payload -D "$DEV" --uefi "$HOME/mu-silicium" -j 16 > /tmp/cf-tcp2-pay.log 2>&1
  echo "payload rc=$?"
  rm -f /tmp/tcp2-k.macho
  MTOOLS_SKIP_CHECK=1 mcopy -i "$PL" ::/EFI/UniXNU/Payloads/kernel.macho /tmp/tcp2-k.macho 2>/dev/null
  cp -f /tmp/tcp2-k.macho "$HOME/qemu-esp/EFI/UniXNU/Payloads/kernel.macho" && echo "ESP updated"
fi
echo "TRUSTCACHE_AMFI_PATCH2_DONE $(date)"
