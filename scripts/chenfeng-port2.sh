#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/chenfeng-port2.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

DEV="$HOME/UniXNU-chenfeng"

python3 - "$DEV" <<'PYEOF'
import pathlib, sys
dev = pathlib.Path(sys.argv[1])

f = dev / "configs/chenfeng_defconfig"
s = f.read_text(encoding="utf-8")
s = s.replace('CONFIG_XNU_CRYPTO_BOOTSTRAP="source"', 'CONFIG_XNU_CRYPTO_BOOTSTRAP="prelinked"')
s = s.replace("CONFIG_XNU_ARMVIRT_PLATFORM=y", "# CONFIG_XNU_ARMVIRT_PLATFORM is not set")
extra = """
# Components the QEMU reference links and the original kexts need: the
# original AMFI panics with "No PMGR" without the PMGR bridge, and the ARM
# timer / panic / trust-cache / code-signing hashes are what bsd_init touches.
CONFIG_XNU_SHENG_PMGR=y
CONFIG_XNU_NATIVE_ARCH_TIMER=y
CONFIG_XNU_NATIVE_PAN=y
CONFIG_XNU_DT_PANIC_REGION=y
CONFIG_XNU_TRUST_CACHE_RUNTIME=y
CONFIG_XNU_NATIVE_CS_HASH_CACHE=y
# No-op hooks for probes of components this device does not link.
CONFIG_XNU_EXTRA_LD_ARCHIVES="{tree}/build/link-stubs/libLinkStubs.a"
"""
if "CONFIG_XNU_SHENG_PMGR" not in s:
    s = s.rstrip("\n") + "\n" + extra
f.write_text(s, encoding="utf-8")
print("defconfig updated")

b = dev / "board.toml"
t = b.read_text(encoding="utf-8")
if "build-link-stubs.py" not in t:
    t = t.replace('  "build-arm-driver.py NativeVirtioConsole",',
                  '  "build-arm-driver.py NativeVirtioConsole",\n'
                  '  "build-link-stubs.py",\n'
                  '  "build-platform-power.py",')
    b.write_text(t, encoding="utf-8", newline="\n")
    print("archives updated")
PYEOF

echo "== defconfig =="
grep -n "CONFIG_" "$DEV/configs/chenfeng_defconfig"
echo "== archives =="
sed -n '/^archives = \[/,/^\]/p' "$DEV/board.toml"

export PATH="/opt/unixnu-linux/bin:$PATH"
export UNIXNU_TOOLCHAIN=/opt/unixnu-linux
export UNIXNU_UEFI="$HOME/mu-silicium"
GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"
cd "$HOME/UniXNU" || exit 1
./unixnu defconfig chenfeng_defconfig -D "$DEV" 2>&1 | tail -2
echo "=== build $(date) ==="
./unixnu build kernel -D "$DEV" --local-drivers "$HOME/chenfeng-local/drivers" -j 16 > /tmp/chenfeng-port2.log 2>&1
echo "rc=$?"
grep -n "== kernel: archive" /tmp/chenfeng-port2.log | head -15
grep -n "referenced from\|symbol(s) not found\|failed\|error:" /tmp/chenfeng-port2.log | head -20
tail -6 /tmp/chenfeng-port2.log
ls -l "$HOME/UniXNU/out/chenfeng/kernel/kernel.macho" 2>/dev/null
echo "CHENFENG_PORT2_DONE $(date)"
