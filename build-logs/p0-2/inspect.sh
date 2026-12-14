#!/usr/bin/env bash
# P0-2 step 3: structural + FAT-level readback of the historical baseline.
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
O="$W/build-logs/p0-2"
exec >"$O/inspect.log" 2>&1
TMP=$(mktemp -d /tmp/p0-2.XXXXXX)
trap 'rm -rf "$TMP"' EXIT
echo "inspect time: $(date -Iseconds)"
echo
python3 - "$W/out/vendor_boot-chenfeng.img" "$W/out/chenfeng-payload.img" <<'PY'
import hashlib, struct, sys
from pathlib import Path
vb_path, payload_path = (Path(x) for x in sys.argv[1:3])
vb = vb_path.read_bytes()
payload = payload_path.read_bytes()
PAGE = 4096
def align(v, a=PAGE): return -(-v // a) * a
print('=== vendor_boot-chenfeng.img ===')
print('bytes:', len(vb), 'magic:', vb[:8])
ver, page = struct.unpack_from('<2I', vb, 8)
addr, size = struct.unpack_from('<2I', vb, 20)
dtb_size, = struct.unpack_from('<I', vb, 2100)
TABLE = 28 + 2048 + 4 + 16 + 8 + 8
tsize, tcount, tentry, bcs = struct.unpack_from('<4I', vb, TABLE)
print(f'version={ver} page={page} ramdisk_size={size} ramdisk_addr={hex(addr)}')
print(f'dtb_size={dtb_size} table={tsize}/{tcount} bootconfig={bcs}')
dtb_start = align(page + size)
table_start = align(dtb_start + dtb_size)
bc_start = align(table_start + tsize)
fb = vb[-64:]
orig, voff, vsize = struct.unpack_from('>3Q', fb, 12)
print(f'footer={fb[:4]} vbmeta_offset={voff} vbmeta_size={vsize} original={orig}')
print(f'bounds: partition={len(vb)} content_end={align(bc_start+bcs)+vsize} within={align(bc_start+bcs)+vsize <= len(vb)}')
ram = vb[page:page+size]
print('ramdisk sha256:', hashlib.sha256(ram).hexdigest())
print('payload  sha256:', hashlib.sha256(payload).hexdigest())
print('embedded FAT == standalone payload:', ram == payload)
print('ramdisk first 16 bytes:', ram[:16].hex())
# BPB
bps, = struct.unpack_from('<H', ram, 11)
spc = ram[13]
resv, nfats, rootent, totsec16, media, spf16 = struct.unpack_from('<HBHHBH', ram, 14)
totsec32, = struct.unpack_from('<I', ram, 32)
spf32, = struct.unpack_from('<I', ram, 36)
print(f'BPB: bytes/sector={bps} sectors/cluster={spc} reserved={resv} fats={nfats} root_entries={rootent}')
print(f'BPB: totsec16={totsec16} media={media:#x} spf16={spf16} totsec32={totsec32} spf32={spf32}')
fstype_off = 54 if spf16 else 82
print('BPB fs type string:', ram[fstype_off:fstype_off+8])
tot = totsec16 or totsec32
spf = spf16 or spf32
root_secs = (rootent * 32 + bps - 1) // bps
data_secs = tot - (resv + nfats*spf + root_secs)
clusters = data_secs // spc
kind = 'FAT12' if clusters < 4085 else ('FAT16' if clusters < 65525 else 'FAT32')
print(f'computed: total_sectors={tot} sectors_per_fat={spf} clusters={clusters} -> {kind}')
print(f'volume size = {tot*bps} bytes ({tot*bps/1048576:.2f} MiB)')
PY
echo
echo "=== FAT content (read-only mtools) ==="
python3 - "$W/out/chenfeng-payload.img" "$TMP/payload.img" <<'PY'
import sys
from pathlib import Path
Path(sys.argv[2]).write_bytes(Path(sys.argv[1]).read_bytes())
print('copied payload to temp for mtools:', sys.argv[2])
PY
echo "--- root listing"
mdir -i "$TMP/payload.img" :: 2>&1 | head -20
echo "--- EFI/UniXNU listing"
mdir -i "$TMP/payload.img" ::/EFI/UniXNU 2>&1 | head -20
echo "--- /EFI/UniXNU/unixnu.toml"
mcopy -i "$TMP/payload.img" ::/EFI/UniXNU/unixnu.toml "$TMP/cfg.toml" 2>/dev/null && cat "$TMP/cfg.toml"
echo "--- root unixnu.toml (if any)"
mcopy -i "$TMP/payload.img" ::/unixnu.toml "$TMP/cfg2.toml" 2>/dev/null && cat "$TMP/cfg2.toml"
echo "INSPECT_DONE"
