#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/capacity-tools.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1

echo "=== TianoCompress availability ==="
which TianoCompress 2>/dev/null || echo "not on PATH"
find "$W/chenfeng-mu" -name 'TianoCompress' -type f 2>/dev/null | head -5
find "$HOME/UniXNU-fork" -name 'TianoCompress' -type f 2>/dev/null | head -5
echo
echo "=== mkfs.fat / mtools ==="
which mkfs.fat mkfs.vfat mcopy 2>/dev/null || echo "none on PATH"
echo
echo "=== arithmetic: kernel + ADT + trustcache + FAT vs capacity ==="
python3 - <<'PY'
kernel = 93634560
adt = 15000       # kernel.macho.adt estimate
trust = 91753     # StaticTrustCache size from ios27 inputs
fat_overhead = 200000
raw = kernel + adt + trust + fat_overhead
capacity = 99696640
print(f'kernel:        {kernel:>12,} ({kernel/1048576:.2f} MiB)')
print(f'ADT est:       {adt:>12,}')
print(f'trustcache:    {trust:>12,}')
print(f'FAT overhead:  {fat_overhead:>12,}')
print(f'raw payload:   {raw:>12,} ({raw/1048576:.2f} MiB)')
print(f'capacity:      {capacity:>12,} ({capacity/1048576:.2f} MiB)')
print(f'margin:        {capacity-raw:>12,} ({(capacity-raw)/1048576:.2f} MiB)')
print('fits uncompressed:', raw <= capacity)
PY
echo "CAPACITY_TOOLS_DONE"
