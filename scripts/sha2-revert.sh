#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/sha2-revert.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

F="$HOME/UniXNU/out/chenfeng/tree/.cache/xnu-work/libkern/crypto/corecrypto_sha2.c"
python3 - "$F" <<'PYEOF'
import re, sys
p = sys.argv[1]
s = open(p, encoding="utf-8").read()
guard = """	if (__improbable(g_crypto_funcs == NULL)) {
		/* CHENFENG_NO_CRYPTO_FUNCS: entropy_init() runs before the
		 * corecrypto kext registers its function table, so the first
		 * SHA512 calls have no dispatch table. Do nothing instead of
		 * dereferencing NULL; the real table arrives with the kext. */
		return;
	}
"""
n = s.count(guard)
s = s.replace(guard, "")
open(p, "w", encoding="utf-8", newline="\n").write(s)
print("removed", n, "guards")
PYEOF
grep -c "CHENFENG_NO_CRYPTO_FUNCS" "$F" || true

export PATH="/opt/unixnu-linux/bin:$PATH"
export UNIXNU_TOOLCHAIN=/opt/unixnu-linux
export UNIXNU_UEFI="$HOME/mu-silicium"
GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"
cd "$HOME/UniXNU" || exit 1
echo "== rebuild $(date) =="
./unixnu build kernel -D "$HOME/UniXNU-chenfeng" --local-drivers "$HOME/chenfeng-local/drivers" -j 16 2>&1 | tail -6
echo "KERNEL_RC=${PIPESTATUS[0]}"
NOCTF="$HOME/UniXNU/out/chenfeng/tree/build/xnu/ios-obj/DEVELOPMENT_ARM64_BCM2837/mach.development.bcm2837.unstripped.noctf"
cp "$NOCTF" "$HOME/qemu-esp/EFI/UniXNU/Payloads/kernel.macho" && echo "ESP payload refreshed"
echo "SHA2_REVERT_DONE $(date)"
