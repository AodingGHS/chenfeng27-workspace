#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/adtmin-verify.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
TMP="$W/build-logs/run"
python3 "$HOME/UniXNU-chenfeng/scripts/make-chenfeng-adt.py" --output "$TMP/verify.adt" \
  --dram-size 0x200000000 --owned-memory-size 0x200000000 --chip-id 8015 \
  --cpu-regs 0,0x100,0x200,0x300,0x400,0x500,0x600,0x700 --psci-method smc --trust-cache
echo "=== /cpus subtree ==="
dtc -I dtb -O dts "$TMP/verify.adt" 2>/dev/null | awk '/cpus \{/,/^\t\};/' | head -50
echo
echo "=== any Apple topology keys left? ==="
for k in cpu-id cluster-id cluster-type die-cluster-id cluster-core-id l2-cache-id l3-cache-id; do
  n=$(dtc -I dtb -O dts "$TMP/verify.adt" 2>/dev/null | grep -c "$k")
  echo "  $k: $n"
done
echo
echo "=== strings in the shipped payload.img ==="
for k in cpu-id cluster-id l2-cache-id; do
  printf '  %-12s %s\n' "$k" "$(grep -c "$k" "$HOME/UniXNU/out/chenfeng/payload/payload.img" 2>/dev/null || echo 0)"
done
echo "ADTMIN_VERIFY_DONE"
