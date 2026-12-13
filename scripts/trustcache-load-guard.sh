#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/trustcache-load-guard.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

F="$HOME/UniXNU/out/chenfeng/tree/.cache/xnu-work/bsd/kern/kern_trustcache.c"
python3 - "$F" <<'PYEOF'
import sys
p = sys.argv[1]
s = open(p, encoding="utf-8").read()
if "CHENFENG_NO_AMFI_LOAD" in s:
    print("already patched")
    raise SystemExit(0)
old = """	/* Nothing to do when the runtime isn't set */
	if (trust_cache_rt == NULL) {
		return;
	}

	if (amfi->TrustCache.version < 1) {"""
new = """	/* Nothing to do when the runtime isn't set */
	if (trust_cache_rt == NULL) {
		return;
	}

	/* CHENFENG_NO_AMFI_LOAD: the AMFI interface is not registered in this
	 * boot order (trust_cache_runtime_init() skipped the runtime), so there is
	 * nothing to load the static cache through. */
	if (amfi == NULL) {
		printf("unable to load static trust cache: AMFI interface not available\\n");
		return;
	}

	if (amfi->TrustCache.version < 1) {"""
if old not in s:
    raise SystemExit("anchor not found")
open(p, "w", encoding="utf-8", newline="\n").write(s.replace(old, new, 1))
print("load_static_trust_cache guarded")
PYEOF
grep -n -A5 "CHENFENG_NO_AMFI_LOAD" "$F" | head -8

export PATH="/opt/unixnu-linux/bin:$PATH"
export UNIXNU_TOOLCHAIN=/opt/unixnu-linux
export UNIXNU_UEFI="$HOME/mu-silicium"
GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"
DEV="$HOME/UniXNU-chenfeng"
cd "$HOME/UniXNU" || exit 1
echo "=== kernel $(date) ==="
./unixnu build kernel -D "$DEV" --local-drivers "$HOME/chenfeng-local/drivers" -j 16 > /tmp/cf-tcl.log 2>&1
echo "kernel rc=$?"
grep -n "error:" /tmp/cf-tcl.log | head -3
tail -2 /tmp/cf-tcl.log
echo "=== payload $(date) ==="
./unixnu build payload -D "$DEV" --uefi "$HOME/mu-silicium" -j 16 > /tmp/cf-tcl-pay.log 2>&1
echo "payload rc=$?"
PL="$HOME/UniXNU/out/chenfeng/payload/payload.img"
rm -f /tmp/tcl-k.macho
MTOOLS_SKIP_CHECK=1 mcopy -i "$PL" ::/EFI/UniXNU/Payloads/kernel.macho /tmp/tcl-k.macho 2>/dev/null
cp -f /tmp/tcl-k.macho "$HOME/qemu-esp/EFI/UniXNU/Payloads/kernel.macho" && echo "ESP updated"
echo "TRUSTCACHE_LOAD_GUARD_DONE $(date)"
