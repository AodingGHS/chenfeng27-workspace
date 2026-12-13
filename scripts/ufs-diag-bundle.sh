#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/ufs-diag-bundle.log"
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

cp -f "$DEV/board.toml" "$TMP/board.toml.before-bundle"
cp -f "$D" "$TMP/adt.before-bundle"

echo "=== ADT zero values ==="
python3 - "$D" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
for old, new in {
    "('cluster-type', b'P' if performance else b'E'),": "('cluster-type', struct.pack('<I', 0)),",
    "('l2-cache-id', struct.pack('<I', cluster)),": "('l2-cache-id', struct.pack('<I', 0)),",
    "('l2-cache-size', struct.pack('<I', 0x200000)),": "('l2-cache-size', struct.pack('<I', 0)),",
    "('l2-access-penalty', struct.pack('<I', 0x1e)),": "('l2-access-penalty', struct.pack('<I', 0)),",
}.items():
    assert old in t, old
    t = t.replace(old, new, 1)
p.write_text(t)
print('ADT zeroed')
PY

build_one () {
  ARG="$1"; NAME="$2"
  echo
  echo "=== $NAME: $ARG ==="
  cp -f "$TMP/board.toml.before-bundle" "$DEV/board.toml"
  python3 - "$DEV/board.toml" "$ARG" <<'PY'
import pathlib, re, sys
p = pathlib.Path(sys.argv[1]); arg = sys.argv[2]
t = p.read_text()
if '"cpus=1"' not in t:
    t = t.replace('kernel_args = [\n', 'kernel_args = [\n  "cpus=1",\n', 1)
for word in arg.split():
    if ('"%s"' % word) not in t:
        t = t.replace('kernel_args = [\n', 'kernel_args = [\n  "%s",\n' % word, 1)
t = re.sub(r'^entry_probe_[^\n]*\n', '', t, flags=re.M)
t = t.replace('panic_screen = false\n', 'panic_screen = true\n')
p.write_text(t)
PY
  export CHENFENG_PMGR_FULL=1
  ./unixnu build payload -D "$DEV" --uefi "$HOME/mu-silicium" \
    --trust-cache "$W/out/ipad-trust.bundle" -j 16 > "$TMP/${NAME}_payload.log" 2>&1
  echo "payload rc=$?"
  ./unixnu vendor_boot -D "$DEV" --stock "$W/out/vendor_boot.img" \
    --ramdisk "$HOME/UniXNU/out/chenfeng/payload/payload.img" --ramdisk-addr 0x2000000 \
    -o "$W/out/vendor_boot-chenfeng-ipad-$NAME.img" 2>&1 | tail -1
  sha256sum "$W/out/vendor_boot-chenfeng-ipad-$NAME.img"
}

build_one "native-ufs-probe=2"  "ufsprobe2"
build_one "native-ufs-probe=6"  "ufsprobe6"
build_one "native-ufs-probe=7"  "ufsprobe7"
build_one "native-ufs-probe=10" "ufsprobe10"
build_one "native-ufs-probe=11" "ufsprobe11"
build_one "pmgr=2 native-ufs-root=1" "ufsroot1"

echo
echo "=== revert board.toml + generator ==="
cp -f "$TMP/board.toml.before-bundle" "$DEV/board.toml"
cp -f "$TMP/adt.before-bundle" "$D"
echo "UFS_DIAG_BUNDLE_DONE $(date)"
