#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/prelinked-with-entropy-patch.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

DEV="$HOME/UniXNU-chenfeng"
python3 - "$DEV" <<'PYEOF'
import pathlib, sys
dev = pathlib.Path(sys.argv[1])
f = dev / "configs/chenfeng_defconfig"
s = f.read_text(encoding="utf-8")
s = s.replace('CONFIG_XNU_CRYPTO_BOOTSTRAP="source"', 'CONFIG_XNU_CRYPTO_BOOTSTRAP="prelinked"')
f.write_text(s, encoding="utf-8")
print("bootstrap -> prelinked (the original corecrypto kext is the only PRNG provider)")
b = dev / "board.toml"
t = b.read_text(encoding="utf-8")
if "com.apple.kec.corecrypto" not in t:
    start = t.index("roots = [")
    end = t.index("]", start) + 1
    block = '''roots = [
  "com.apple.driver.AppleARMPlatform",
  "com.apple.filesystems.apfs",
  "com.apple.kec.corecrypto",
  "com.apple.driver.AppleMobileFileIntegrity",
  "com.apple.driver.ApplePMGR",
  "com.apple.kext.CoreTrust",
  "com.apple.security.AppleImage4",
]'''
    t = t[:start] + block + t[end:]
    b.write_text(t, encoding="utf-8", newline="\n")
    print("corecrypto back in roots")
PYEOF
grep -n "CRYPTO_BOOTSTRAP" "$DEV/configs/chenfeng_defconfig"

export PATH="/opt/unixnu-linux/bin:$PATH"
export UNIXNU_TOOLCHAIN=/opt/unixnu-linux
export UNIXNU_UEFI="$HOME/mu-silicium"
GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"
cd "$HOME/UniXNU" || exit 1
./unixnu defconfig chenfeng_defconfig -D "$DEV" 2>&1 | tail -2
echo "=== kernel $(date) ==="
./unixnu build kernel -D "$DEV" --local-drivers "$HOME/chenfeng-local/drivers" -j 16 > /tmp/cf-pre.log 2>&1
echo "kernel rc=$?"
tail -3 /tmp/cf-pre.log
echo "=== payload $(date) ==="
./unixnu build payload -D "$DEV" --uefi "$HOME/mu-silicium" -j 16 > /tmp/cf-pre-pay.log 2>&1
echo "payload rc=$?"
tail -2 /tmp/cf-pre-pay.log
PL="$HOME/UniXNU/out/chenfeng/payload/payload.img"
rm -f /tmp/pre-k.macho
MTOOLS_SKIP_CHECK=1 mcopy -i "$PL" ::/EFI/UniXNU/Payloads/kernel.macho /tmp/pre-k.macho 2>/dev/null
ls -l /tmp/pre-k.macho 2>/dev/null
cp -f /tmp/pre-k.macho "$HOME/qemu-esp/EFI/UniXNU/Payloads/kernel.macho" 2>/dev/null && echo "ESP updated"
echo "PRELINKED_WITH_ENTROPY_PATCH_DONE $(date)"
