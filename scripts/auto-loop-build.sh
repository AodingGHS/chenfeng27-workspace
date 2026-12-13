#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/auto-loop-build.log"
TMP="$W/build-logs/run"
mkdir -p "$(dirname "$LOG")" "$TMP"
exec >"$LOG" 2>&1

echo "=== UEFI (BCB then boot; marker path derived) $(date) ==="
cd "$HOME/mu-silicium" || exit 1
. .venv/bin/activate 2>/dev/null
python3 build_uefi.py -d chenfeng 2>&1 | tail -4
grep -n 'DarwinBoot.c:[0-9]*:[0-9]*: error' /home/sx/mu-silicium/Build/BUILDLOG_chenfengPkg.txt | tail -5
ls -l Mu-chenfeng.img
cp -f Mu-chenfeng.img "$W/out/Mu-chenfeng-auto.img"
sha256sum "$W/out/Mu-chenfeng-auto.img"

export PATH="/opt/unixnu-linux/bin:$PATH"
export UNIXNU_TOOLCHAIN=/opt/unixnu-linux
export UNIXNU_UEFI="$HOME/mu-silicium"
GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"
DEV="$HOME/UniXNU-chenfeng"
KC="$HOME/UniXNU/out/ipsw/21H461/kernelcache.decompressed"
cd "$HOME/UniXNU" || exit 1
cp -f "$DEV/board.toml" "$TMP/board.toml.before-auto"

echo
echo "=== kernel $(date) ==="
unset CHENFENG_PMGR_FULL
./unixnu defconfig chenfeng_defconfig -D "$DEV" > /dev/null 2>&1
./unixnu build kernel -D "$DEV" --local-drivers "$HOME/chenfeng-local/drivers" \
  --kernelcache "$KC" --skip-preflight -j 16 > "$TMP/auto_1.log" 2>&1
echo "pass1 rc=$?"
export CHENFENG_PMGR_FULL=1
./unixnu build kernel -D "$DEV" --local-drivers "$HOME/chenfeng-local/drivers" \
  --kernelcache "$KC" --skip-preflight -j 16 > "$TMP/auto_2.log" 2>&1
echo "pass2 rc=$?"
grep -n 'error:' "$TMP/auto_2.log" | head -5
sha256sum "$HOME/UniXNU/out/chenfeng/kernel/kernel.macho" 2>/dev/null

build_one () {
  ARG="$1"; NAME="$2"
  echo
  echo "=== $NAME: $ARG ==="
  cp -f "$TMP/board.toml.before-auto" "$DEV/board.toml"
  python3 - "$DEV/board.toml" "$ARG" <<'PY'
import pathlib, re, sys
p = pathlib.Path(sys.argv[1]); arg = sys.argv[2]
t = p.read_text()
t = re.sub(r'^  "(native-ufs-[^"]*|pmgr=[^"]*|cpus=[^"]*)",\n', '', t, flags=re.M)
words = ['cpus=1'] + arg.split()
t = t.replace('kernel_args = [\n', 'kernel_args = [\n' + ''.join('  "%s",\n' % w for w in words), 1)
t = re.sub(r'^entry_probe_[^\n]*\n', '', t, flags=re.M)
t = t.replace('panic_screen = false\n', 'panic_screen = true\n')
p.write_text(t)
PY
  export CHENFENG_PMGR_FULL=1
  ./unixnu build payload -D "$DEV" --uefi "$HOME/mu-silicium" \
    --trust-cache "$W/out/ipad-trust.bundle" -j 16 > "$TMP/${NAME}_payload.log" 2>&1
  echo "payload rc=$?"
  PAY="$HOME/UniXNU/out/chenfeng/payload/payload.img"
  MARK="$TMP/payload-${NAME}.img"
  cp -f "$PAY" "$MARK"
  printf 'auto\n' > "$TMP/marker.txt"
  MTOOLS_SKIP_CHECK=1 mcopy -o -i "$MARK" "$TMP/marker.txt" ::/EFI/UniXNU/Payloads/fastboot 2>&1 | tail -1
  MTOOLS_SKIP_CHECK=1 mdir -i "$MARK" ::/EFI/UniXNU/Payloads 2>&1 | grep -i fastboot
  ./unixnu vendor_boot -D "$DEV" --stock "$W/out/vendor_boot.img" \
    --ramdisk "$MARK" --ramdisk-addr 0x2000000 \
    -o "$W/out/vendor_boot-chenfeng-ipad-$NAME.img" 2>&1 | tail -1
  sha256sum "$W/out/vendor_boot-chenfeng-ipad-$NAME.img"
}

build_one "native-ufs-fwfmt=2 native-ufs-autocode=1" "autofw2"
build_one "native-ufs-fwfmt=3 native-ufs-autocode=1" "autofw3"

echo
echo "=== revert board.toml ==="
cp -f "$TMP/board.toml.before-auto" "$DEV/board.toml"
echo "AUTO_LOOP_BUILD_DONE $(date)"
