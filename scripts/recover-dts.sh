#!/usr/bin/env bash
# The board DTS this repository used was untracked and got overwritten. The check compiled it into
# build-logs/sm8635/hardware.dtb, so decompile that to recover the exact nodes it tested.
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/recover-dts.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
cd "$W" || exit 1
which dtc || echo "dtc missing"
for dtb in build-logs/sm8635/hardware.dtb build-logs/sm8635/ios-27.0.1-24A446/hardware.dtb; do
  [ -f "$dtb" ] || continue
  echo "=== $dtb ($(stat -c%s "$dtb") bytes) ==="
  out="/tmp/$(basename "$(dirname "$dtb")")-recovered.dts"
  dtc -q -I dtb -O dts "$dtb" -o "$out" 2>&1 | head -5
  echo "--- $out ($(wc -l < "$out") lines) ---"
  head -40 "$out"
  echo "..."
  echo "=== enabled cpu nodes ==="
  grep -n -E 'cpu@[0-9]|status|enable-method|timebase|unixnu,adt-name|interrupt-controller@|ufshc@|psci|timer' "$out" | head -40
  echo
done
echo "RECOVER_DTS_DONE"
