#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/sha2-patch.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

F="$HOME/UniXNU/out/chenfeng/tree/.cache/xnu-work/libkern/crypto/corecrypto_sha2.c"
python3 - "$F" <<'PYEOF'
import sys
p = sys.argv[1]
s = open(p, encoding="utf-8").read()
if "CHENFENG_NO_CRYPTO_FUNCS" in s:
    print("already patched")
    raise SystemExit(0)

guard = """	if (__improbable(g_crypto_funcs == NULL)) {
		/* CHENFENG_NO_CRYPTO_FUNCS: entropy_init() runs before the
		 * corecrypto kext registers its function table, so the first
		 * SHA512 calls have no dispatch table. Do nothing instead of
		 * dereferencing NULL; the real table arrives with the kext. */
		return;
	}
"""

for fn in ("SHA512_Init", "SHA512_Update", "SHA512_Final"):
    marker = "const struct ccdigest_info *di;\n"
    idx = s.index(fn + "(")
    m = s.index(marker, idx)
    insert_at = m + len(marker)
    s = s[:insert_at] + guard + s[insert_at:]

open(p, "w", encoding="utf-8", newline="\n").write(s)
print("patched SHA512_Init/Update/Final with a NULL guard")
PYEOF
grep -n -A6 "CHENFENG_NO_CRYPTO_FUNCS" "$F" | head -20

export PATH="/opt/unixnu-linux/bin:$PATH"
export UNIXNU_TOOLCHAIN=/opt/unixnu-linux
export UNIXNU_UEFI="$HOME/mu-silicium"
GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"
cd "$HOME/UniXNU" || exit 1
echo "== rebuild kernel $(date) =="
./unixnu build kernel -D "$HOME/UniXNU-chenfeng" --local-drivers "$HOME/chenfeng-local/drivers" -j 16 2>&1 | tail -10
echo "KERNEL_RC=${PIPESTATUS[0]}"
ls -l "$HOME/UniXNU/out/chenfeng/kernel/kernel.macho" 2>/dev/null
cp "$HOME/UniXNU/out/chenfeng/kernel/kernel.macho" "$HOME/qemu-esp/EFI/UniXNU/Payloads/kernel.macho" 2>/dev/null && echo "ESP updated"
echo "SHA2_PATCH_DONE $(date)"
