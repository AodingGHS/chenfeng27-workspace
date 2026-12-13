#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/ufs-r2-wrapper.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
cat > "$HOME/UniXNU/scripts/build-native-ufs.sh" <<'EOS'
#!/usr/bin/env bash
# Build the native UFS (ShengUfs) driver and place the archive at the canonical
# path the kernel link expects (build/sheng-ufs/libShengUfs.a).
# build-arm-driver.py already adds -DNATIVE_VERIFIED_BLOCK=1 etc. for NativeUfs;
# --verified-root is only accepted for NativeVirtioBlock, so it is not passed here.
set -e
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
rm -rf "$ROOT/build/native-ufs"
python3 "$ROOT/scripts/build-arm-driver.py" NativeUfs
mkdir -p "$ROOT/build/sheng-ufs"
cp -f "$ROOT/build/native-ufs/libNativeUfs.a" "$ROOT/build/sheng-ufs/libShengUfs.a"
ls -l "$ROOT/build/sheng-ufs/libShengUfs.a"
EOS
chmod +x "$HOME/UniXNU/scripts/build-native-ufs.sh"
cat "$HOME/UniXNU/scripts/build-native-ufs.sh"
echo "UFS_R2_WRAPPER_DONE"
