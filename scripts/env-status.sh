#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/env-status.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
B="$HOME/chenfeng-local/ios27"
echo "=== ~/chenfeng-local/ios27 ==="
ls -la "$B" 2>/dev/null | head -20
for d in xnu IOStorageFamily AvailabilityVersions; do
  if [ -d "$B/$d/.git" ]; then
    echo
    echo "=== $d ==="
    git -C "$B/$d" log -1 --format='HEAD %H%n  %s%n  %cd' 2>/dev/null
    git -C "$B/$d" status --porcelain 2>/dev/null | head -5
  fi
done
echo
echo "=== AvailabilityVersions feeds ==="
ls -d "$HOME"/UniXNU/out/feeds/AvailabilityVersions-* 2>/dev/null
for d in "$HOME"/UniXNU/out/feeds/AvailabilityVersions-*; do
  [ -d "$d/.git" ] || continue
  echo "-- $d"
  git -C "$d" log -1 --format='  HEAD %H %s' 2>/dev/null
  ls "$d" | head -5
done
echo
echo "=== cached availability tools ==="
ls -l "$HOME/UniXNU/out/chenfeng/tree/build/availability/availability" 2>/dev/null
ls -l "$HOME/UniXNU/out/feeds/AvailabilityVersions-1c8ff76f/availability.pl" 2>/dev/null
echo
echo "=== toolchain tools referenced by check_ufs.sh ==="
ls -l /opt/unixnu-linux/CommandLineTools/usr/libexec/migcom 2>/dev/null
ls -l /opt/unixnu-linux/XcodeDefault.xctoolchain/usr/bin/iig 2>/dev/null
/opt/unixnu-linux/llvm/bin/clang-24 --version 2>/dev/null | head -2
clang --version 2>/dev/null | head -2
echo "ENV_STATUS_DONE"
