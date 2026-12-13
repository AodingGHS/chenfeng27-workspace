#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/single-prng-patch.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

F="$HOME/UniXNU/out/chenfeng/tree/.cache/xnu-work/osfmk/prng/prng_random.c"
python3 - "$F" <<'PYEOF'
import sys
p = sys.argv[1]
s = open(p, encoding="utf-8").read()
if "CHENFENG_SINGLE_PRNG" in s:
    print("already patched")
    raise SystemExit(0)
old = """	assert(cpu_number() == master_cpu);
	assert(!prng_ready);
"""
new = """	assert(cpu_number() == master_cpu);
	if (__improbable(prng_ready)) {
		/* CHENFENG_SINGLE_PRNG: the source provider registers the kernel
		 * PRNG during EARLY_BOOT, then the original com.apple.kec.corecrypto
		 * kext registers it a second time at its kmod_start. Keep the first
		 * provider instead of asserting (a x86-style "only one registrant"
		 * assumption that Apple's own boot order satisfies, ours does not). */
		return;
	}
"""
if old not in s:
    raise SystemExit("register_and_init_prng prologue not found")
s = s.replace(old, new, 1)
open(p, "w", encoding="utf-8", newline="\n").write(s)
print("prng_random.c patched: second registration becomes a no-op")
PYEOF
grep -n -A8 "CHENFENG_SINGLE_PRNG" "$F" | head -14

DEV="$HOME/UniXNU-chenfeng"
python3 - "$DEV" <<'PYEOF'
import pathlib, sys
dev = pathlib.Path(sys.argv[1])
f = dev / "configs/chenfeng_defconfig"
s = f.read_text(encoding="utf-8")
s = s.replace('CONFIG_XNU_CRYPTO_BOOTSTRAP="prelinked"', 'CONFIG_XNU_CRYPTO_BOOTSTRAP="source"')
f.write_text(s, encoding="utf-8")
print("bootstrap -> source")
PYEOF

export PATH="/opt/unixnu-linux/bin:$PATH"
export UNIXNU_TOOLCHAIN=/opt/unixnu-linux
export UNIXNU_UEFI="$HOME/mu-silicium"
GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"
cd "$HOME/UniXNU" || exit 1
./unixnu defconfig chenfeng_defconfig -D "$DEV" 2>&1 | tail -2
echo "=== kernel $(date) ==="
./unixnu build kernel -D "$DEV" --local-drivers "$HOME/chenfeng-local/drivers" -j 16 > /tmp/cf-prng2.log 2>&1
echo "kernel rc=$?"
tail -3 /tmp/cf-prng2.log
echo "=== payload $(date) ==="
./unixnu build payload -D "$DEV" --uefi "$HOME/mu-silicium" -j 16 > /tmp/cf-prng2-pay.log 2>&1
echo "payload rc=$?"
tail -2 /tmp/cf-prng2-pay.log
PL="$HOME/UniXNU/out/chenfeng/payload/payload.img"
rm -f /tmp/single-k.macho
MTOOLS_SKIP_CHECK=1 mcopy -i "$PL" ::/EFI/UniXNU/Payloads/kernel.macho /tmp/single-k.macho 2>/dev/null
ls -l /tmp/single-k.macho 2>/dev/null
cp -f /tmp/single-k.macho "$HOME/qemu-esp/EFI/UniXNU/Payloads/kernel.macho" 2>/dev/null && echo "ESP updated with the single-PRNG kernel"
echo "SINGLE_PRNG_PATCH_DONE $(date)"
