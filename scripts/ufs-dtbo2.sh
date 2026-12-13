#!/usr/bin/env bash
# dtbo_stock.img is a Qualcomm dtbo container (magic 0xd7b7ab1e). Parse its table, decode each
# overlay, and pull the UFS-related nodes. Evidence only.
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
OUT="$W/build-logs/sm8635/ufs-enable"
LOG="$W/build-logs/ufs-dtbo2.log"
mkdir -p "$OUT" "$(dirname "$LOG")"
exec >"$LOG" 2>&1
python3 - "$W/out/dtbo_stock.img" "$OUT" <<'PY'
import struct, subprocess, sys
from pathlib import Path

blob = Path(sys.argv[1]).read_bytes()
out = Path(sys.argv[2])
magic, total_size, header_size, entry_size, entry_count, entries_offset, page_size, version = \
    struct.unpack_from('<8I', blob, 0)
print(f'magic={magic:#x} total={total_size} header={header_size} entry_size={entry_size} '
      f'count={entry_count} entries_offset={entries_offset} page={page_size} version={version}')
assert magic == 0xd7b7ab1e, 'not a Qualcomm dtbo'

decoded = 0
for index in range(entry_count):
    base = entries_offset + index * entry_size
    dt_size, dt_offset = struct.unpack_from('<II', blob, base)
    if dt_size == 0 or dt_offset + dt_size > len(blob):
        print(f'entry {index}: empty or out of range (size={dt_size} offset={dt_offset})')
        continue
    ident = struct.unpack_from('<I', blob, base + 8)[0]
    rev = struct.unpack_from('<I', blob, base + 12)[0]
    raw = blob[dt_offset:dt_offset + dt_size]
    dts = out / f'overlay-{index}.dts'
    done = subprocess.run(['dtc', '-I', 'dtb', '-O', 'dts', '-o', str(dts)],
                          input=raw, capture_output=True)
    status = 'ok' if done.returncode == 0 else 'fail'
    decoded += 1 if done.returncode == 0 else 0
    text = dts.read_text() if dts.exists() else ''
    hits = [n for n in ('ufshc@1d84000', 'ufsphy', 'apps_smmu', 'qmp-ufs', 'ufs_mem_hc',
                        'ufs_mem_phy', 'gcc_ufs') if n in text]
    print(f'entry {index}: id={ident:#x} rev={rev:#x} size={dt_size} decode={status} hits={hits}')
print('decoded:', decoded)
PY
echo
echo "=== UFS-related sections ==="
for f in "$OUT"/overlay-*.dts; do
  if grep -q -E 'ufshc@1d84000|ufsphy|apps_smmu|qmp-ufs' "$f" 2>/dev/null; then
    echo "--- $(basename "$f")"
    grep -n -E 'ufshc@1d84000|ufsphy|apps_smmu|qmp-ufs|status' "$f" | head -30
  fi
done
echo "UFS_DTBO2_DONE"
