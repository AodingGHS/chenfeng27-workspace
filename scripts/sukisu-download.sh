#!/usr/bin/env bash
# Download the SukiSU assets that match this device (KMI android14-6.1), push the device-side
# tools to /data/local/tmp, and print ksud's usage.
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
OUT="$W/out/sukisu"
LOG="$W/build-logs/sukisu-download.log"
mkdir -p "$OUT" "$(dirname "$LOG")"
exec >"$LOG" 2>&1
GW=$(ip route | awk '/^default/ {print $3; exit}')
export HTTP_PROXY="http://$GW:7890" HTTPS_PROXY="http://$GW:7890"
export http_proxy="$HTTP_PROXY" https_proxy="$HTTPS_PROXY"
BASE="https://github.com/SukiSU-Nova/SukiSU-Nova/releases/download/v3.0.0"

fetch() {
  local name="$1"
  if [ -f "$OUT/$name" ]; then echo "cached: $name"; return 0; fi
  echo "download: $name"
  curl -sSL --fail --max-time 600 -o "$OUT/$name" "$BASE/$name" && echo "  ok $(stat -c%s "$OUT/$name") bytes"
}

fetch ksud-aarch64-linux-android
fetch ksuinit-aarch64
fetch lkm-aarch64-android14-6.1_kernelsu.ko
fetch SukiSU_Nova_v3.0.0_35000-arm64-v8a-release.apk

echo
echo "=== files ==="
ls -l "$OUT"
echo
echo "=== hashes ==="
sha256sum "$OUT"/* | sed 's#/mnt/e/新建文件夹 (2)/out/sukisu/#  #'
echo
echo "=== push to the device ==="
ADB="/mnt/c/Users/25092/AppData/Local/Android/platform-tools/adb.exe"
"$ADB" push "$OUT/ksud-aarch64-linux-android" /data/local/tmp/ksud 2>&1 | tail -1
"$ADB" push "$OUT/lkm-aarch64-android14-6.1_kernelsu.ko" /data/local/tmp/kernelsu.ko 2>&1 | tail -1
"$ADB" shell "chmod 755 /data/local/tmp/ksud; ls -l /data/local/tmp/ksud /data/local/tmp/kernelsu.ko"
echo
echo "=== ksud usage ==="
"$ADB" shell "/data/local/tmp/ksud --help" 2>&1 | head -40
echo "=== ksud boot-patch usage ==="
"$ADB" shell "/data/local/tmp/ksud boot-patch --help" 2>&1 | head -30
echo "SUKISU_DOWNLOAD_DONE"
