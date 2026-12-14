#!/usr/bin/env bash
# P0-1 step 1: read-only sampling of every candidate file (hash + length + mtime).
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
OUT="$W/build-logs/p0-1"
LOG="$OUT/sample.log"
mkdir -p "$OUT"
exec >"$LOG" 2>&1
echo "sample time: $(date -Iseconds)  tz=$(date +%Z)"
echo "host: $(uname -srm)"
echo
sample() {
  local p="$1"
  if [ ! -e "$p" ]; then
    printf 'MISSING  %s\n' "$p"; return
  fi
  if [ ! -f "$p" ]; then
    printf 'NOTFILE  %s\n' "$p"; return
  fi
  local n s h m
  n=$(stat -c%s "$p" 2>/dev/null) || { printf 'UNREADABLE  %s\n' "$p"; return; }
  h=$(sha256sum "$p" 2>/dev/null | cut -d' ' -f1) || { printf 'UNREADABLE  %s\n' "$p"; return; }
  m=$(stat -c%y "$p" 2>/dev/null)
  printf 'OK  %12s  %s  %s  %s\n' "$n" "$h" "$m" "$p"
}
# workspace candidates from the task table
sample "$W/out/Mu-chenfeng-firstboot.img"
sample "$W/out/vendor_boot-chenfeng27-firstboot.img"
sample "$W/out/firstboot/kernel.macho"
sample "$W/out/firstboot/ramdisk2.img"
sample "$W/out/firstboot/espsrc/EFI/UniXNU/unixnu.toml"
sample "$W/build-logs/firstboot/kernel.macho.adt"
sample "$W/ios27/inputs/24A446/d93ap/StaticTrustCache"
# C: copies
sample "/mnt/c/cf/uefi.img"
sample "/mnt/c/cf/vb-firstboot.img"
sample "/mnt/c/cf/restore/vendor_boot-stock.img"
# the packaging-recorded raw FATs (A/B rounds)
sample "$W/out/firstboot/ramdisk.img"
sample "$W/out/firstboot/espsrc/EFI/UniXNU/kernel.macho"
sample "$W/out/firstboot/espsrc/EFI/UniXNU/kernel.macho.adt"
sample "$W/out/firstboot/espsrc/EFI/UniXNU/kernel.macho.trustcache"
echo
echo "=== C:\\cf inventory ==="
ls -la /mnt/c/cf/ 2>/dev/null
echo
echo "=== packaging logs present? ==="
for f in firstboot-package.log firstboot-package2.log firstboot-package3.log firstboot-final.log; do
  [ -f "$W/build-logs/$f" ] && printf 'OK  %s\n' "$f" || printf 'MISSING  %s\n' "$f"
done
echo "SAMPLE_DONE"
