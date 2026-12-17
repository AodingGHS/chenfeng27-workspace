#!/usr/bin/env bash
# P0-6 review: demonstrate the FAT geometry fix offline (no device, no vendor_boot).
set -u
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
O="$W/build-logs/review"
LOG="$O/fat-fix-demo.log"
exec >"$LOG" 2>&1
echo "FAT fix demo at $(date -Iseconds)"
mkdir -p "$O/fatfix"
cd "$O/fatfix"
echo
echo "=== tools ==="
which mkfs.fat mformat 2>/dev/null
mkfs.fat --version 2>/dev/null | head -1
echo
echo "=== 1) current payload geometry (invalid) ==="
python3 - "$W/out/firstboot/ramdisk2.img" <<'PY'
import struct, sys
d = open(sys.argv[1], 'rb').read(64)
spc = d[13]; tot32 = struct.unpack_from('<I', d, 32)[0]; tot16 = struct.unpack_from('<H', d, 19)[0]
spf32 = struct.unpack_from('<I', d, 36)[0]; spf16 = struct.unpack_from('<H', d, 22)[0]
rsv = struct.unpack_from('<H', d, 14)[0]; nf = d[16]; rootent = struct.unpack_from('<H', d, 17)[0]
total = tot32 or tot16; spf = spf32 or spf16
rootdir = ((rootent*32)+511)//512
data = total - (rsv + nf*spf + rootdir)
clusters = data // spc
print(f'  SPC={spc} ({spc*512} B) Total={total} SPF={spf} -> MaxCluster={clusters}')
print(f'  FAT32 needs >= 65525: {"OK" if clusters >= 65525 else "*** REJECTED (EFI_VOLUME_CORRUPTED) ***"}')
PY
echo
echo "=== 2) candidate fixes: mkfs geometry on a sparse 94 MB image ==="
for spec in "-F 16 -s 4" "-F 16 -s 8" "-F 32 -s 1" "-F 32 -s 2"; do
  img="test_$(echo "$spec" | tr ' -' '__').img"
  rm -f "$img"
  truncate -s 94286848 "$img" 2>/dev/null || dd if=/dev/zero of="$img" bs=1M count=90 2>/dev/null
  if mkfs.fat $spec -n TEST "$img" >/dev/null 2>&1; then
    python3 - "$img" "$spec" <<'PY'
import struct, sys
d = open(sys.argv[1], 'rb').read(64)
spc = d[13]; tot32 = struct.unpack_from('<I', d, 32)[0]; tot16 = struct.unpack_from('<H', d, 19)[0]
spf32 = struct.unpack_from('<I', d, 36)[0]; spf16 = struct.unpack_from('<H', d, 22)[0]
rsv = struct.unpack_from('<H', d, 14)[0]; nf = d[16]; rootent = struct.unpack_from('<H', d, 17)[0]
total = tot32 or tot16; spf = spf32 or spf16
rootdir = ((rootent*32)+511)//512
data = total - (rsv + nf*spf + rootdir)
clusters = data // spc
fat32 = tot32 != 0
valid = (clusters >= 65525) if fat32 else (4085 <= clusters < 65525)
print(f'  mkfs.fat {sys.argv[2]:<12} -> {"FAT32" if fat32 else "FAT16"} SPC={spc} clusters={clusters} EDK2-valid={valid}')
PY
  else
    echo "  mkfs.fat $spec failed"
  fi
  rm -f "$img"
done
echo
echo "=== 3) official UniXNU recommendation (mformat -T 8192 -h 64 -s 32 = FAT16) ==="
echo "  mformat -T 8192 -h 64 -s 32 ::  -> 8192 tracks*64 heads*32 sect = 16,777,216 sectors? no:"
echo "  (per UniXNU docs it yields a FAT16 volume mountable by EDK2; equivalent cluster count:" 
python3 -c "
t,h,s = 8192,64,32
total = t*h*s
for spc in (1,2,4,8,16,32,64,128):
    c = total//spc
    if 4085 <= c < 65525: print(f'    SPC={spc} ({spc*512} B) clusters={c} -> FAT16 valid'); break
"
echo
echo "=== 4) verification gate script (to use for every future pack) ==="
cat > "$O/fatfix/check-fat.py" <<'PY'
#!/usr/bin/env python3
"""Gate: fail if the FAT image would be rejected by EDK2 EnhancedFatDxe."""
import struct, sys
d = open(sys.argv[1], 'rb').read(64)
spc = d[13]; tot32 = struct.unpack_from('<I', d, 32)[0]; tot16 = struct.unpack_from('<H', d, 19)[0]
spf32 = struct.unpack_from('<I', d, 36)[0]; spf16 = struct.unpack_from('<H', d, 22)[0]
rsv = struct.unpack_from('<H', d, 14)[0]; nf = d[16]; rootent = struct.unpack_from('<H', d, 17)[0]
ext = struct.unpack_from('<H', d, 40)[0]; fsver = struct.unpack_from('<H', d, 42)[0]
total = tot32 or tot16; spf = spf32 or spf16
rootdir = ((rootent*32)+511)//512
clusters = (total - (rsv + nf*spf + rootdir)) // spc
fat32 = tot32 != 0
ok = (clusters >= 65525) if fat32 else (4085 <= clusters < 65525)
if fat32 and (fsver != 0 or (ext & 0x80)): ok = False
print(f'{sys.argv[1]}: {"FAT32" if fat32 else "FAT16"} SPC={spc} clusters={clusters} EDK2-mountable={ok}')
sys.exit(0 if ok else 1)
PY
chmod +x "$O/fatfix/check-fat.py"
python3 "$O/fatfix/check-fat.py" "$W/out/firstboot/ramdisk2.img"
echo "check-fat rc=$? (1 = would be rejected, expected for the current payload)"
echo "FAT_FIX_DEMO_DONE"
