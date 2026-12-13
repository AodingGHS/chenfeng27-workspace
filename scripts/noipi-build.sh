#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/noipi-build.log"
TMP="$W/build-logs/run"
mkdir -p "$(dirname "$LOG")" "$TMP"
exec >"$LOG" 2>&1

export PATH="/opt/unixnu-linux/bin:$PATH"
export UNIXNU_TOOLCHAIN=/opt/unixnu-linux
export UNIXNU_UEFI="$HOME/mu-silicium"
GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"
DEV="$HOME/UniXNU-chenfeng"
X="$HOME/UniXNU/out/chenfeng/tree/.cache/xnu-work"
KC="$HOME/UniXNU/out/ipsw/21H461/kernelcache.decompressed"
cd "$HOME/UniXNU" || exit 1

echo "=== machine_routines.c: no-op IPIs on a single CPU ==="
cp -f "$X/osfmk/arm64/machine_routines.c" "$TMP/machine_routines.c.before-ipi"
python3 - "$X/osfmk/arm64/machine_routines.c" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()

# 1. drop the noreturn attributes so callers may continue
guard = '#if !defined(HAS_IPI)\n__dead2\n#endif\n'
n = t.count(guard)
t = t.replace(guard, '')
print('removed %d __dead2 guard(s)' % n)

# 2. turn the four panics into single-CPU no-ops
repls = [
    ('\tpanic("Platform does not support ACC Fast IPI");\n',
     '\t/* chenfeng bring-up: a single online CPU has nobody to signal, and the\n'
     '\t * scheduler still makes progress on the timer interrupt. */\n'
     '\tif (ml_get_cpu_count() > 1) {\n'
     '\t\tpanic("Platform does not support ACC Fast IPI");\n'
     '\t}\n'),
    ('\tpanic("Platform does not support ACC Fast IPI deferral");\n',
     '\tif (ml_get_cpu_count() > 1) {\n'
     '\t\tpanic("Platform does not support ACC Fast IPI deferral");\n'
     '\t}\n'),
    ('\tpanic("Platform does not support ACC Fast IPI retraction");\n',
     '\tif (ml_get_cpu_count() > 1) {\n'
     '\t\tpanic("Platform does not support ACC Fast IPI retraction");\n'
     '\t}\n'),
]
for old, new in repls:
    assert old in t, old
    t = t.replace(old, new, 1)
p.write_text(t)
print('IPI panics now guarded by ml_get_cpu_count() > 1')
PY

echo
echo "=== ADT zero values + cpus=1 ==="
D="$DEV/scripts/make-chenfeng-adt.py"
cp -f "$D" "$TMP/adt.before-noipi"
cp -f "$DEV/board.toml" "$TMP/board.toml.before-noipi"
python3 - "$D" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
subs = {
    "('cluster-type', b'P' if performance else b'E'),": "('cluster-type', struct.pack('<I', 0)),",
    "('l2-cache-id', struct.pack('<I', cluster)),": "('l2-cache-id', struct.pack('<I', 0)),",
    "('l2-cache-size', struct.pack('<I', 0x200000)),": "('l2-cache-size', struct.pack('<I', 0)),",
    "('l2-access-penalty', struct.pack('<I', 0x1e)),": "('l2-access-penalty', struct.pack('<I', 0)),",
}
for old, new in subs.items():
    assert old in t, old
    t = t.replace(old, new, 1)
p.write_text(t)
PY
python3 - "$DEV/board.toml" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
if '"cpus=1"' not in t:
    t = t.replace('kernel_args = [\n', 'kernel_args = [\n  "cpus=1",\n', 1)
    p.write_text(t)
print('cpus=1 present')
PY

echo
echo "=== pass 1: kernel, PMGR stub $(date) ==="
unset CHENFENG_PMGR_FULL
rm -f "$HOME/UniXNU/out/chenfeng/kernel/kernel.macho" "$HOME/UniXNU/out/chenfeng/kernel/kernel.json"
./unixnu build kernel -D "$DEV" --local-drivers "$HOME/chenfeng-local/drivers" \
  --kernelcache "$KC" --skip-preflight -j 16 > "$TMP/ipi1.log" 2>&1
echo "pass1 rc=$?"
tail -2 "$TMP/ipi1.log"
grep -n "error:" "$TMP/ipi1.log" | head -5

echo
echo "=== pass 2: real PMGR bridge $(date) ==="
export CHENFENG_PMGR_FULL=1
./unixnu build kernel -D "$DEV" --local-drivers "$HOME/chenfeng-local/drivers" \
  --kernelcache "$KC" --skip-preflight -j 16 > "$TMP/ipi2.log" 2>&1
echo "pass2 rc=$?"
grep -n "PASS:\|Original executable differs\|error:" "$TMP/ipi2.log" | tail -4
sha256sum "$HOME/UniXNU/out/chenfeng/kernel/kernel.macho"

echo
echo "=== payload $(date) ==="
./unixnu build payload -D "$DEV" --uefi "$HOME/mu-silicium" \
  --trust-cache "$W/out/ipad-trust.bundle" -j 16 > "$TMP/ipi_payload.log" 2>&1
echo "payload rc=$?"
tail -2 "$TMP/ipi_payload.log"

echo
echo "=== vendor_boot $(date) ==="
./unixnu vendor_boot -D "$DEV" --stock "$W/out/vendor_boot.img" \
  --ramdisk "$HOME/UniXNU/out/chenfeng/payload/payload.img" --ramdisk-addr 0x2000000 \
  -o "$W/out/vendor_boot-chenfeng-ipad-noipi.img" 2>&1 | tail -2
sha256sum "$W/out/vendor_boot-chenfeng-ipad-noipi.img"

echo
echo "=== revert board.toml + generator ==="
cp -f "$TMP/board.toml.before-noipi" "$DEV/board.toml"
cp -f "$TMP/adt.before-noipi" "$D"
echo "NOIPI_BUILD_DONE $(date)"
