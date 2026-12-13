#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/dtb-extract.log"
RUN="$W/build-logs/run"
mkdir -p "$(dirname "$LOG")" "$RUN"
exec >"$LOG" 2>&1
python3 - "/mnt/e/新建文件夹 (2)/out/vendor_boot.img" "$RUN/stock.dtb" <<'PY'
import pathlib, struct, sys
src, dst = sys.argv[1], sys.argv[2]
blob = pathlib.Path(src).read_bytes()
hdr_version = struct.unpack_from('<I', blob, 8)[0]
page = struct.unpack_from('<I', blob, 12)[0]
vrd_size = struct.unpack_from('<I', blob, 24)[0]
# v3/v4 header: cmdline is 2048 bytes at offset 28 -> tags_addr 2076, dtb_addr 2080, dtb_size 2084
dtb_addr = struct.unpack_from('<I', blob, 2080)[0]
dtb_size = struct.unpack_from('<I', blob, 2084)[0]
print('header ver  :', hdr_version)
print('page        :', page)
print('ramdisk size:', vrd_size)
print('dtb addr    :', hex(dtb_addr))
print('dtb size    :', dtb_size)
hdr = page
off = hdr + ((vrd_size + page - 1) // page) * page
if dtb_size and blob[off:off + 4] != b'\xd0\x0d\xfe\xed':
    idx = blob.find(b'\xd0\x0d\xfe\xed', 0)
    print('FDT magic not at expected offset; first magic at', hex(idx))
    off = idx if idx >= 0 else off
cand = blob[off:off + (dtb_size or 65536)]
print('candidate starts with:', cand[:4].hex(), 'bytes', len(cand))
if cand[:4] == b'\xd0\x0d\xfe\xed':
    pathlib.Path(dst).write_bytes(cand)
    print('wrote', dst, len(cand), 'bytes')
else:
    print('not an FDT; skipped')
PY

if [ -s "$RUN/stock.dtb" ]; then
  echo
  echo "=== UFS / PHY / GCC nodes ==="
  fdtget -l "$RUN/stock.dtb" / 2>/dev/null | head -40
  echo
  fdtdump "$RUN/stock.dtb" 2>/dev/null | grep -n "ufs\|qcom,gcc\|gcc@" | head -30
fi
echo "DTB_EXTRACT_DONE"
