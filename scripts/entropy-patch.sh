#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/entropy-patch.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

F="$HOME/UniXNU/out/chenfeng/tree/.cache/xnu-work/osfmk/prng/entropy.c"
python3 - "$F" <<'PYEOF'
import sys
p = sys.argv[1]
s = open(p, encoding="utf-8").read()
if "CHENFENG_ENTROPY_ORDER" in s:
    print("already patched")
    raise SystemExit(0)

# 1. include the crypto registration header so g_crypto_funcs is visible
anchor = '#include <prng/entropy.h>'
if anchor in s:
    s = s.replace(anchor, anchor + '\n#include <libkern/crypto/register_crypto.h>', 1)
else:
    raise SystemExit("include anchor not found")

# 2. a flag that records whether the SHA512 context is usable
marker = "static struct entropy_data entropy_data;"
if marker in s:
    s = s.replace(marker, marker + '\n\n/* CHENFENG_ENTROPY_ORDER: the source corecrypto provider calls\n * register_and_init_prng() before it registers g_crypto_funcs, so the first\n * SHA512 calls have no dispatch table. Record that so the provide path can\n * decline instead of dereferencing NULL. */\nstatic SECURITY_READ_ONLY_LATE(bool) entropy_sha512_ready;', 1)
else:
    # fall back: insert right before entropy_init
    s = s.replace("__startup_func\nvoid\nentropy_init(void)",
                  "/* CHENFENG_ENTROPY_ORDER: see the comment below. */\nstatic SECURITY_READ_ONLY_LATE(bool) entropy_sha512_ready;\n\n__startup_func\nvoid\nentropy_init(void)", 1)

# 3. guard the SHA512_Init call
old_init = "\tSHA512_Init(&entropy_data.sha512_ctx);"
new_init = ("\tif (__improbable(g_crypto_funcs == NULL)) {\n"
            "\t\tentropy_sha512_ready = false;\n"
            "\t} else {\n"
            "\t\tSHA512_Init(&entropy_data.sha512_ctx);\n"
            "\t\tentropy_sha512_ready = true;\n"
            "\t}")
if old_init not in s:
    raise SystemExit("SHA512_Init call not found")
s = s.replace(old_init, new_init, 1)

# 4. make entropy_provide decline when the context was never initialised
old_prov = "entropy_provide(size_t *entropy_size, void *entropy, __unused void *arg)\n{"
new_prov = old_prov + ("\n\tif (__improbable(!entropy_sha512_ready)) {\n"
                       "\t\t/* CHENFENG_ENTROPY_ORDER: no dispatch table was available at\n"
                       "\t\t * entropy_init(); the PRNG starts from the bootseed instead. */\n"
                       "\t\t*entropy_size = 0;\n"
                       "\t\treturn 0;\n"
                       "\t}")
if old_prov not in s:
    raise SystemExit("entropy_provide signature not found")
s = s.replace(old_prov, new_prov, 1)
open(p, "w", encoding="utf-8", newline="\n").write(s)
print("entropy.c patched")
PYEOF
grep -n -A8 "CHENFENG_ENTROPY_ORDER" "$F" | head -20

export PATH="/opt/unixnu-linux/bin:$PATH"
export UNIXNU_TOOLCHAIN=/opt/unixnu-linux
export UNIXNU_UEFI="$HOME/mu-silicium"
GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"
cd "$HOME/UniXNU" || exit 1
echo "=== rebuild $(date) ==="
./unixnu build kernel -D "$HOME/UniXNU-chenfeng" --local-drivers "$HOME/chenfeng-local/drivers" -j 16 > /tmp/cf-entropy.log 2>&1
echo "rc=$?"
tail -6 /tmp/cf-entropy.log
ls -l "$HOME/UniXNU/out/chenfeng/kernel/kernel.macho" 2>/dev/null
cp -f "$HOME/UniXNU/out/chenfeng/kernel/kernel.macho" "$HOME/qemu-esp/EFI/UniXNU/Payloads/kernel.macho" 2>/dev/null && echo "ESP updated"
echo "ENTROPY_PATCH_DONE $(date)"
