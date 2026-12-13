#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/dtb-extract2.log"
RUN="$W/build-logs/run"
mkdir -p "$(dirname "$LOG")" "$RUN"
exec >"$LOG" 2>&1
python3 - "/mnt/e/新建文件夹 (2)/out/vendor_boot.img" "$RUN/stock.dtb" <<'PY'
import pathlib, struct, sys
blob = pathlib.Path(sys.argv[1]).read_bytes()
idx = blob.find(b'\xd0\x0d\xfe\xed')
print('FDT magic at', hex(idx))
totalsize = struct.unpack_from('>I', blob, idx + 4)[0]
print('FDT totalsize', totalsize)
cand = blob[idx:idx + totalsize]
pathlib.Path(sys.argv[2]).write_bytes(cand)
print('wrote', len(cand), 'bytes')
PY

D="$RUN/stock.dtb"
[ -s "$D" ] || exit 1
echo "=== root children ==="
fdtget -l "$D" / 2>/dev/null | head
echo
echo "=== soc children ==="
fdtget -l "$D" /soc 2>/dev/null | head -40
echo
echo "=== ufs nodes ==="
for n in $(fdtget -l "$D" /soc 2>/dev/null | grep -i ufs); do
  echo "--- /soc/$n ---"
  for p in compatible reg interrupts clocks clock-names power-domains iommus resets status; do
    v=$(fdtget -t x "$D" "/soc/$n" "$p" 2>/dev/null) && echo "  $p = $v"
  done
  fdtget -t s "$D" "/soc/$n" compatible 2>/dev/null | sed 's/^/  compatible(str) = /'
done
echo "DTB2_DONE"
