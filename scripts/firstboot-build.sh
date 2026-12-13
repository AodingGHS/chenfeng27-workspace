#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/firstboot-build.log"
TMP="$W/build-logs/run"
mkdir -p "$(dirname "$LOG")" "$TMP"
exec >"$LOG" 2>&1

export PATH="/opt/unixnu-linux/bin:$PATH"
export UNIXNU_TOOLCHAIN=/opt/unixnu-linux
export UNIXNU_UEFI="$HOME/mu-silicium"
GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"
DEV="$HOME/UniXNU-chenfeng"
KC="$HOME/UniXNU/out/ipsw/21H461/kernelcache.decompressed"
cd "$HOME/UniXNU" || exit 1
cp -f "$DEV/board.toml" "$TMP/board.toml.before-firstboot"

echo "=== driver is built by the archive recipe inside the tree ==="

echo
echo "=== board args: cpus=1 pmgr=2 native-ufs-root=1 dma=1 ==="
python3 - "$DEV/board.toml" <<'PY'
import pathlib, re, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
t = re.sub(r'^  "(native-ufs-[^"]*|pmgr=[^"]*|cpus=[^"]*)",\n', '', t, flags=re.M)
words = ['cpus=1', 'pmgr=2', 'native-ufs-root=1', 'native-ufs-dma=1']
t = t.replace('kernel_args = [\n', 'kernel_args = [\n' + ''.join('  "%s",\n' % w for w in words), 1)
t = re.sub(r'^entry_probe_[^\n]*\n', '', t, flags=re.M)
t = t.replace('panic_screen = false\n', 'panic_screen = true\n')
p.write_text(t)
print('args set')
PY

echo
echo "=== pass 1 $(date) ==="
unset CHENFENG_PMGR_FULL
./unixnu defconfig chenfeng_defconfig -D "$DEV" > /dev/null 2>&1
./unixnu build kernel -D "$DEV" --local-drivers "$HOME/chenfeng-local/drivers" \
  --kernelcache "$KC" --skip-preflight -j 16 > "$TMP/fb_1.log" 2>&1
echo "pass1 rc=$?"
grep -n 'error:' "$TMP/fb_1.log" | head -5

echo "=== pass 2 $(date) ==="
export CHENFENG_PMGR_FULL=1
./unixnu build kernel -D "$DEV" --local-drivers "$HOME/chenfeng-local/drivers" \
  --kernelcache "$KC" --skip-preflight -j 16 > "$TMP/fb_2.log" 2>&1
echo "pass2 rc=$?"
grep -n 'error:' "$TMP/fb_2.log" | head -5
sha256sum "$HOME/UniXNU/out/chenfeng/kernel/kernel.macho" 2>/dev/null

echo
echo "=== payload + vendor_boot $(date) ==="
./unixnu build payload -D "$DEV" --uefi "$HOME/mu-silicium" \
  --trust-cache "$W/out/ipad-trust.bundle" -j 16 > "$TMP/fb_payload.log" 2>&1
echo "payload rc=$?"
grep -h 'kernel args' "$TMP/fb_payload.log" | cut -c1-140
./unixnu vendor_boot -D "$DEV" --stock "$W/out/vendor_boot.img" \
  --ramdisk "$HOME/UniXNU/out/chenfeng/payload/payload.img" --ramdisk-addr 0x2000000 \
  -o "$W/out/vendor_boot-chenfeng-ipad-firstboot.img" 2>&1 | tail -1
sha256sum "$W/out/vendor_boot-chenfeng-ipad-firstboot.img"

echo
echo "=== revert board args ==="
cp -f "$TMP/board.toml.before-firstboot" "$DEV/board.toml"
echo "FIRSTBOOT_BUILD_DONE $(date)"
