#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/ufs-wd-build.log"
TMP="$W/build-logs/run"
mkdir -p "$(dirname "$LOG")" "$TMP"
exec >"$LOG" 2>&1

export PATH="/opt/unixnu-linux/bin:$PATH"
export UNIXNU_TOOLCHAIN=/opt/unixnu-linux
export UNIXNU_UEFI="$HOME/mu-silicium"
GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"
DEV="$HOME/UniXNU-chenfeng"
D="$DEV/scripts/make-chenfeng-adt.py"
cd "$HOME/UniXNU" || exit 1

cp -f "$DEV/board.toml" "$TMP/board.toml.before-wd"
cp -f "$D" "$TMP/adt.before-wd"

build_one () {
  ARG="$1"; NAME="$2"
  echo
  echo "=== $NAME: $ARG ==="
  cp -f "$TMP/board.toml.before-wd" "$DEV/board.toml"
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
  grep -h 'kernel args' "$TMP/${NAME}_payload.log" | cut -c1-110
  ./unixnu vendor_boot -D "$DEV" --stock "$W/out/vendor_boot.img" \
    --ramdisk "$HOME/UniXNU/out/chenfeng/payload/payload.img" --ramdisk-addr 0x2000000 \
    -o "$W/out/vendor_boot-chenfeng-ipad-$NAME.img" 2>&1 | tail -1
  sha256sum "$W/out/vendor_boot-chenfeng-ipad-$NAME.img"
}

build_one "native-ufs-probe=10 native-ufs-dma=1" "ufswd10"
build_one "native-ufs-probe=9"                   "ufswd9"

echo
echo "=== revert board.toml + generator ==="
cp -f "$TMP/board.toml.before-wd" "$DEV/board.toml"
cp -f "$TMP/adt.before-wd" "$D"
echo "UFS_WD_BUILD_DONE $(date)"
