#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/prng-reinit.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

F="$HOME/UniXNU/out/chenfeng/tree/.cache/xnu-work/osfmk/prng/prng_random.c"
python3 - "$F" <<'PYEOF'
import sys
p = sys.argv[1]
s = open(p, encoding="utf-8").read()
old = """	if (__improbable(prng_ready)) {
		/* CHENFENG_SINGLE_PRNG: the source provider registers the kernel
		 * PRNG during EARLY_BOOT, then the original com.apple.kec.corecrypto
		 * kext registers it a second time at its kmod_start. Keep the first
		 * provider instead of asserting (a x86-style "only one registrant"
		 * assumption that Apple's own boot order satisfies, ours does not). */
		return;
	}
"""
new = """	/* CHENFENG_SINGLE_PRNG: the source provider registers the kernel PRNG
	 * during EARLY_BOOT and the original com.apple.kec.corecrypto kext
	 * registers it again at its kmod_start. Let the second registration
	 * proceed: the kext hands over its own context, and cckprng_generate()
	 * is later called with that context, so re-initialising is what keeps
	 * both sides consistent. Only the "one registrant" assertion is dropped. */
	if (__improbable(prng_ready)) {
		printf("corecrypto: PRNG registered again, re-initialising with the new provider\\n");
	}
"""
if old not in s:
    raise SystemExit("single-prng block not found")
s = s.replace(old, new, 1)
open(p, "w", encoding="utf-8", newline="\n").write(s)
print("prng patch: second registration re-initialises instead of returning")
PYEOF
grep -n -A6 "CHENFENG_SINGLE_PRNG" "$F" | head -12

export PATH="/opt/unixnu-linux/bin:$PATH"
export UNIXNU_TOOLCHAIN=/opt/unixnu-linux
export UNIXNU_UEFI="$HOME/mu-silicium"
GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"
cd "$HOME/UniXNU" || exit 1
echo "=== kernel $(date) ==="
./unixnu build kernel -D "$HOME/UniXNU-chenfeng" --local-drivers "$HOME/chenfeng-local/drivers" -j 16 > /tmp/cf-prng3.log 2>&1
echo "kernel rc=$?"
tail -3 /tmp/cf-prng3.log
echo "=== payload $(date) ==="
./unixnu build payload -D "$HOME/UniXNU-chenfeng" --uefi "$HOME/mu-silicium" -j 16 > /tmp/cf-prng3-pay.log 2>&1
echo "payload rc=$?"
PL="$HOME/UniXNU/out/chenfeng/payload/payload.img"
rm -f /tmp/reinit-k.macho
MTOOLS_SKIP_CHECK=1 mcopy -i "$PL" ::/EFI/UniXNU/Payloads/kernel.macho /tmp/reinit-k.macho 2>/dev/null
ls -l /tmp/reinit-k.macho 2>/dev/null
cp -f /tmp/reinit-k.macho "$HOME/qemu-esp/EFI/UniXNU/Payloads/kernel.macho" 2>/dev/null && echo "ESP updated"
echo "PRNG_REINIT_DONE $(date)"
