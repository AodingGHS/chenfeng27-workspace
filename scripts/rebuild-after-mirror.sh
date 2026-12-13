#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/rebuild-after-mirror.log"
TMP="$W/build-logs/run"
mkdir -p "$(dirname "$LOG")" "$TMP"
exec >"$LOG" 2>&1

export PATH="/opt/unixnu-linux/bin:$PATH"
export UNIXNU_TOOLCHAIN=/opt/unixnu-linux
export UNIXNU_UEFI="$HOME/mu-silicium"
GW=$(ip route | awk '/^default/ {print $3; exit}')
export https_proxy="http://$GW:7890" http_proxy="http://$GW:7890"
export GIT_TERMINAL_PROMPT=0

echo "=== drop the rate-limited GitHub mirror rewrite ==="
git config --global --unset-all url."https://gh-proxy.com/https://github.com".insteadOf 2>/dev/null || true
git config --global --get-regexp 'insteadof' | head -3

DEV="$HOME/UniXNU-chenfeng"
KC="$HOME/UniXNU/out/ipsw/21H461/kernelcache.decompressed"
cd "$HOME/UniXNU" || exit 1
cp -f "$DEV/board.toml" "$TMP/board.toml.before-rb"

echo
echo "=== args: cpus=1 pmgr=2 native-ufs-root=1 dma=1 wait=3 dma-dump=1 ==="
python3 - "$DEV/board.toml" <<'PY'
import pathlib, re, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
t = re.sub(r'^  "(native-ufs-[^"]*|pmgr=[^"]*|cpus=[^"]*)",\n', '', t, flags=re.M)
words = ['cpus=1', 'pmgr=2', 'native-ufs-root=1', 'native-ufs-dma=1', 'native-ufs-wait=3', 'native-ufs-dma-dump=1']
t = t.replace('kernel_args = [\n', 'kernel_args = [\n' + ''.join('  "%s",\n' % w for w in words), 1)
t = re.sub(r'^entry_probe_[^\n]*\n', '', t, flags=re.M)
t = t.replace('panic_screen = false\n', 'panic_screen = true\n')
p.write_text(t)
PY

echo "=== pass 1 $(date) ==="
unset CHENFENG_PMGR_FULL
./unixnu defconfig chenfeng_defconfig -D "$DEV" > /dev/null 2>&1
./unixnu build kernel -D "$DEV" --local-drivers "$HOME/chenfeng-local/drivers" \
  --kernelcache "$KC" --skip-preflight -j 16 > "$TMP/rb_1.log" 2>&1
echo "pass1 rc=$?"
grep -n 'error:\|429\|failed' "$TMP/rb_1.log" | head -6
tail -3 "$TMP/rb_1.log"

echo "=== pass 2 $(date) ==="
export CHENFENG_PMGR_FULL=1
./unixnu build kernel -D "$DEV" --local-drivers "$HOME/chenfeng-local/drivers" \
  --kernelcache "$KC" --skip-preflight -j 16 > "$TMP/rb_2.log" 2>&1
echo "pass2 rc=$?"
grep -n 'error:' "$TMP/rb_2.log" | head -6
sha256sum "$HOME/UniXNU/out/chenfeng/kernel/kernel.macho" 2>/dev/null

echo "=== payload $(date) ==="
./unixnu build payload -D "$DEV" --uefi "$HOME/mu-silicium" \
  --trust-cache "$W/out/ipad-trust.bundle" -j 16 > "$TMP/rb_payload.log" 2>&1
echo "payload rc=$?"
./unixnu vendor_boot -D "$DEV" --stock "$W/out/vendor_boot.img" \
  --ramdisk "$HOME/UniXNU/out/chenfeng/payload/payload.img" --ramdisk-addr 0x2000000 \
  -o "$W/out/vendor_boot-chenfeng-ipad-dmadump.img" 2>&1 | tail -1
sha256sum "$W/out/vendor_boot-chenfeng-ipad-dmadump.img" 2>/dev/null

cp -f "$TMP/board.toml.before-rb" "$DEV/board.toml"
echo "REBUILD_AFTER_MIRROR_DONE $(date)"
