#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/ls2tm-build.log"
TMP="$W/build-logs/run"
mkdir -p "$(dirname "$LOG")" "$TMP"
exec >"$LOG" 2>&1

export PATH="/opt/unixnu-linux/bin:$PATH"
export UNIXNU_TOOLCHAIN=/opt/unixnu-linux
export UNIXNU_UEFI="$HOME/mu-silicium"
GW=$(ip route | awk '/^default/ {print $3; exit}')
export https_proxy="http://$GW:7890" http_proxy="http://$GW:7890"
export CHENFENG_PMGR_FULL=1
DEV="$HOME/UniXNU-chenfeng"
cd "$HOME/UniXNU" || exit 1
cp -f "$DEV/board.toml" "$TMP/board.toml.before-ls2tm"

build_one () {
  NAME="$1"; shift
  echo
  echo "=== payload $NAME: $* ==="
  cp -f "$TMP/board.toml.before-ls2tm" "$DEV/board.toml"
  python3 - "$DEV/board.toml" "$*" <<'PY'
import pathlib, re, sys
p = pathlib.Path(sys.argv[1]); arg = sys.argv[2]
t = p.read_text()
t = re.sub(r'^  "(native-ufs-[^"]*|pmgr=[^"]*|cpus=[^"]*)",\n', '', t, flags=re.M)
words = ['cpus=1', 'pmgr=2', 'native-ufs-root=1', 'native-ufs-dma=1', 'native-ufs-wait=3',
         'native-ufs-dma-bias=34359738368'] + arg.split()
t = t.replace('kernel_args = [\n', 'kernel_args = [\n' + ''.join('  "%s",\n' % w for w in words), 1)
t = re.sub(r'^entry_probe_[^\n]*\n', '', t, flags=re.M)
t = t.replace('panic_screen = false\n', 'panic_screen = true\n')
p.write_text(t)
PY
  ./unixnu build payload -D "$DEV" --uefi "$HOME/mu-silicium" \
    --trust-cache "$W/out/ipad-trust.bundle" -j 16 > "$TMP/ls2tm_${NAME}.log" 2>&1
  echo "payload rc=$?"
  grep -h 'kernel args' "$TMP/ls2tm_${NAME}.log" | cut -c1-190
  ./unixnu vendor_boot -D "$DEV" --stock "$W/out/vendor_boot.img" \
    --ramdisk "$HOME/UniXNU/out/chenfeng/payload/payload.img" --ramdisk-addr 0x2000000 \
    -o "$W/out/vendor_boot-chenfeng-ipad-$NAME.img" 2>&1 | tail -1
  sha256sum "$W/out/vendor_boot-chenfeng-ipad-$NAME.img" 2>/dev/null
}

build_one ls2tm "native-ufs-linkstart=2 native-ufs-tm=1"

cp -f "$TMP/board.toml.before-ls2tm" "$DEV/board.toml"
echo "LS2TM_BUILD_DONE $(date)"
