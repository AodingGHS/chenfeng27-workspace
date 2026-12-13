#!/usr/bin/env bash
# Decompile the stock DTBO and pull out the UFS-related nodes (ufshc, ufsphy, apps_smmu and their
# clock/power references) that the merged Android DT enables. Evidence only; nothing applied yet.
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
OUT="$W/build-logs/sm8635/ufs-enable"
LOG="$W/build-logs/ufs-dtbo.log"
mkdir -p "$OUT" "$(dirname "$LOG")"
exec >"$LOG" 2>&1

echo "=== dtbo format ==="
python3 - "$W/out/dtbo_stock.img" <<'PY'
import struct, sys
blob = open(sys.argv[1], 'rb').read()
off = 0
count = 0
while off < len(blob) and count < 8:
    magic, total = struct.unpack_from('>II', blob, off)
    print(f'entry {count}: offset={off:#x} magic={magic:#010x} size={total}')
    if magic != 0xd00dfeed or total <= 0 or off + total > len(blob):
        break
    off += (total + 7) & ~7
    count += 1
print('total entries:', count)
PY

echo
echo "=== decompile every overlay and collect UFS nodes ==="
python3 - "$W/out/dtbo_stock.img" "$OUT" <<'PY'
import struct, subprocess, sys
from pathlib import Path
blob = Path(sys.argv[1]).read_bytes()
out = Path(sys.argv[2])
off = 0
count = 0
all_nodes = {}
while off < len(blob) and count < 8:
    magic, total = struct.unpack_from('>II', blob, off)
    if magic != 0xd00dfeed or total <= 0 or off + total > len(blob):
        break
    raw = blob[off:off + total]
    dts = out / f'overlay-{count}.dts'
    done = subprocess.run(['dtc', '-I', 'dtb', '-O', 'dts', '-o', str(dts)],
                          input=raw, capture_output=True)
    if done.returncode == 0:
        text = dts.read_text()
        for needle in ('ufshc@', 'ufsphy', 'apps_smmu', 'smmu@', 'ufs_mem_', 'qmp'):
            if needle in text:
                all_nodes.setdefault(count, []).append(needle)
    count += 1
    off += (total + 7) & ~7
print('overlays decoded:', count)
for idx, hits in sorted(all_nodes.items()):
    print(f'overlay {idx}: {sorted(set(hits))}')
PY

echo
echo "=== show the UFS-related sections of the matching overlays ==="
for f in "$OUT"/overlay-*.dts; do
  if grep -q 'ufshc@1d84000\|ufsphy\|apps_smmu' "$f" 2>/dev/null; then
    echo "--- $f"
    grep -n -B 2 -A 6 -E 'ufshc@1d84000|ufsphy|apps_smmu|qmp-ufs' "$f" | head -60
  fi
done
echo "UFS_DTBO_DONE"
