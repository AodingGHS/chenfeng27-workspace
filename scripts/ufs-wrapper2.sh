#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/ufs-wrapper2.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
cat > "$HOME/UniXNU/scripts/build-native-ufs.sh" <<'EOS'
#!/usr/bin/env bash
# Build the native UFS (ShengUfs) driver with the verified-root block support
# and place the archive at the canonical path the kernel link expects.
set -e
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
python3 "$ROOT/scripts/build-arm-driver.py" NativeUfs --verified-root
mkdir -p "$ROOT/build/sheng-ufs"
cp -f "$ROOT/build/native-ufs/libNativeUfs.a" "$ROOT/build/sheng-ufs/libShengUfs.a"
ls -l "$ROOT/build/sheng-ufs/libShengUfs.a"
EOS
chmod +x "$HOME/UniXNU/scripts/build-native-ufs.sh"
cat "$HOME/UniXNU/scripts/build-native-ufs.sh"
echo "UFS_WRAPPER2_DONE"
