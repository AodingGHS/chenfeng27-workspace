#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/root-inspect.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
ZIP="$W/chenfeng-ota_full-OS3.0.310.0.WNJCNXM-user-16.0-d4b8d0785d.zip"
echo "=== zip entries (top) ==="
python3 - "$ZIP" <<'PY'
import sys, zipfile
z = zipfile.ZipFile(sys.argv[1])
names = z.namelist()
print('entries:', len(names))
for n in names[:20]:
    print(f'  {n}  {z.getinfo(n).file_size}')
print('payload.bin present:', 'payload.bin' in names)
PY
echo
echo "=== payload dumper availability ==="
which payload_dumper payload-dumper-go 2>/dev/null || echo "no payload dumper on PATH"
python3 -c "import payload_dumper" 2>&1 | head -2
echo
echo "=== existing extracted images ==="
ls -l "$W/out" 2>/dev/null | head -20
find "$W" -maxdepth 2 -name 'init_boot*.img' -o -maxdepth 2 -name 'boot.img' 2>/dev/null | head
echo "ROOT_INSPECT_DONE"
