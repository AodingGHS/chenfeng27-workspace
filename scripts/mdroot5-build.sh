#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/mdroot5-build.log"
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

cp -f "$D" "$TMP/adt.before-md5"
cp -f "$DEV/board.toml" "$TMP/board.toml.before-md5"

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

echo "=== board.toml: RAMDisk placeholder + rd=md0 + cpus=1 ==="
python3 - "$DEV/board.toml" <<'PY'
import pathlib, re, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
if 'boot_ramdisk = true' not in t:
    t = t.replace('packed_data_ramdisk = true\n', 'packed_data_ramdisk = false\nboot_ramdisk = true\n', 1)
if '"rd=md0"' not in t:
    t = t.replace('kernel_args = [\n', 'kernel_args = [\n  "rd=md0",\n', 1)
t = re.sub(r'^entry_probe_[^\n]*\n', '', t, flags=re.M)
t = t.replace('panic_screen = false\n', 'panic_screen = true\n')
p.write_text(t)
print('board.toml updated')
PY

echo
echo "=== payload $(date) ==="
export CHENFENG_PMGR_FULL=1
./unixnu build payload -D "$DEV" --uefi "$HOME/mu-silicium" \
  --trust-cache "$W/out/ipad-trust.bundle" -j 16 > "$TMP/md5_payload.log" 2>&1
echo "payload rc=$?"
grep -n "make-chenfeng-adt" "$TMP/md5_payload.log" | tail -1

echo
echo "=== boot image with the payload ramdisk $(date) ==="
./unixnu bootimg -D "$DEV" --uefi "$HOME/mu-silicium" \
  --trust-cache "$W/out/ipad-trust.bundle" \
  --ramdisk "$HOME/UniXNU/out/chenfeng/payload/payload.img" \
  -o "$W/out/Mu-chenfeng-mdroot5.img" > "$TMP/md5_bootimg.log" 2>&1
echo "bootimg rc=$?"
tail -3 "$TMP/md5_bootimg.log"
ls -l "$W/out/Mu-chenfeng-mdroot5.img" 2>/dev/null && sha256sum "$W/out/Mu-chenfeng-mdroot5.img"

echo
echo "=== revert board.toml + generator ==="
cp -f "$TMP/board.toml.before-md5" "$DEV/board.toml"
cp -f "$TMP/adt.before-md5" "$D"
echo "MDROOT5_BUILD_DONE $(date)"
