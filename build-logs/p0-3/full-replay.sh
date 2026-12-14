#!/usr/bin/env bash
# P0-3: extract the real ramdisk from the FINAL images, decode all 90 chunks with the
# firmware's own UefiDecompressLib, and compare every byte with the reference FAT.
set -eu
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
O="$W/build-logs/p0-3"
LOG="$O/full-replay.log"
exec >"$LOG" 2>&1
cd "$W"
T="$O/tmp"
rm -rf "$T"; mkdir -p "$T"
echo "replay at $(date -Iseconds)"
echo

echo "=== 1) extract the vendor ramdisk from both FINAL images ==="
python3 - "$T" <<'PY'
import hashlib, struct, sys
from pathlib import Path
W = Path('/mnt/e/新建文件夹 (2)')
T = Path(sys.argv[1])
imgs = {
    'C': W/'out/vendor_boot-chenfeng27-firstboot.img',
    'stockbase': W/'out/vendor_boot-chenfeng27-firstboot-stockbase.img',
}
ramdisks = {}
for name, p in imgs.items():
    d = p.read_bytes()
    ver, page = struct.unpack_from('<2I', d, 8)
    addr, size = struct.unpack_from('<2I', d, 20)
    ram = d[page:page+size]
    h = hashlib.sha256(ram).hexdigest()
    (T/f'{name}.ramdisk').write_bytes(ram)
    ramdisks[name] = (size, h)
    print(f'{name}: file={p.name} header_v={ver} page={page} ramdisk_addr={hex(addr)} '
          f'ramdisk={size} sha256={h}')
print('C == stockbase ramdisk:', ramdisks['C'] == ramdisks['stockbase'])
# UNXNFAT1 header validation on the extracted ramdisk
ram = (T/'C.ramdisk').read_bytes()
magic, logical, chunk, count = struct.unpack_from('<8sQII', ram, 0)
print(f'UNXNFAT1: magic={magic} logical={logical} chunk={chunk} count={count}')
assert magic == b'UNXNFAT1' and chunk == 1048576 and count == 90
hdr_bytes = 24 + count * 8
print(f'table bytes={hdr_bytes}, packed bytes={len(ram)}')
bad = 0
prev_end = hdr_bytes
for i in range(count):
    off, ln = struct.unpack_from('<II', ram, 24 + i*8)
    if off < hdr_bytes or ln < 8 or off + ln > len(ram):
        print(f'  chunk {i}: BAD offset={off} length={ln}'); bad += 1
    if off < prev_end:
        print(f'  chunk {i}: overlap (offset {off} < previous end {prev_end})'); bad += 1
    prev_end = off + ln
print(f'chunk table validation: {count-bad}/{count} ok, {bad} bad')
print(f'last chunk ends at {prev_end} of {len(ram)} packed bytes')
PY

echo
echo "=== 2) decode all 90 chunks with the firmware's UefiDecompressLib ==="
"$O/host_replay" "$T/C.ramdisk" "$T/C.decoded.fat" out/firstboot/ramdisk2.img
echo "replay_exit=$?"

echo
echo "=== 3) byte-for-byte comparison decoded vs the original FAT ==="
cmp -s "$T/C.decoded.fat" out/firstboot/ramdisk2.img && echo "BYTE-IDENTICAL: yes" || echo "BYTE-IDENTICAL: NO"
sha256sum "$T/C.decoded.fat" out/firstboot/ramdisk2.img

echo
echo "=== 4) FAT volume readback of the restored image ==="
mdir -i "$T/C.decoded.fat" ::/EFI/UniXNU 2>&1 | head -15
echo "--- four files: digest + readback"
python3 - "$T" <<'PY'
import hashlib, subprocess, sys
from pathlib import Path
T = Path(sys.argv[1])
fat = T/'C.decoded.fat'
expected = {
    'kernel.macho': ('170b7605cc7b96889707363df0a7f98b1a9a781312a76ca6410d30596cccc8b5', 93683712),
    'kernel.macho.adt': ('b1108217304cd0f68798cec5907fd0348c9b407368ca05f8450ed173393a100e', 10552),
    'kernel.macho.trustcache': ('80b0364868ad73891fa1b1478617aed59d781425e8397c7dd969914afc0536e4', 91753),
    'unixnu.toml': ('e7bb96c7e8644535f267f7900645f4599ecf47de086445ca20931bf3b18d1858', 469),
}
ok = True
for name, (want_sha, want_len) in expected.items():
    dst = T/f'extract-{name}'
    r = subprocess.run(['mcopy', '-i', str(fat), f'::/EFI/UniXNU/{name}', str(dst)],
                       capture_output=True, text=True)
    if r.returncode != 0:
        print(f'  [FAIL] {name}: mcopy failed'); ok = False; continue
    data = dst.read_bytes()
    got = hashlib.sha256(data).hexdigest()
    match = (len(data) == want_len and got == want_sha)
    print(f'  [{"OK" if match else "FAIL"}] {name}: {len(data)} B, sha256 {got[:16]} '
          f'({"match" if match else "MISMATCH"})')
    ok = ok and match
print('FAT readback:', 'PASS' if ok else 'FAIL')
PY

echo
echo "=== 5) negative tests (copies only) ==="
python3 - "$T" <<'PY'
import struct, sys
from pathlib import Path
T = Path(sys.argv[1])
ram = bytearray((T/'C.ramdisk').read_bytes())
# a) truncate the packed stream
tr = ram[:len(ram)-100]
(T/'neg-truncated.ramdisk').write_bytes(tr)
# b) make chunk 5's offset point past the end
bad = bytearray(ram)
struct.pack_into('<I', bad, 24 + 5*8, len(ram) + 1)
(T/'neg-offset.ramdisk').write_bytes(bad)
# c) corrupt chunk 3's compressed bytes
bad2 = bytearray(ram)
off, ln = struct.unpack_from('<II', bad2, 24 + 3*8)
for i in range(min(16, ln)):
    bad2[off+i] ^= 0xFF
(T/'neg-corrupt.ramdisk').write_bytes(bad2)
# d) shrink the logical size (output length anomaly)
bad3 = bytearray(ram)
struct.pack_into('<Q', bad3, 8, 94286848 - 1024)
(T/'neg-logical.ramdisk').write_bytes(bad3)
print('wrote 4 negative copies')
PY
for n in neg-truncated neg-offset neg-corrupt neg-logical; do
  echo "--- $n"
  "$O/host_replay" "$T/$n.ramdisk" "$T/$n.out" out/firstboot/ramdisk2.img 2>&1 | tail -4
  echo "exit=$? (expect non-zero)"
done

echo
echo "=== 6) cross-check with TianoCompress -d on the same chunks ==="
python3 - "$T" <<'PY'
import struct, subprocess, sys
from pathlib import Path
T = Path(sys.argv[1])
ram = (T/'C.ramdisk').read_bytes()
tool = '/home/sx/mu-silicium/Mu_Basecore/BaseTools/Source/C/bin/TianoCompress'
count = struct.unpack_from('<I', ram, 20)[0]
out = bytearray()
bad = 0
for i in range(count):
    off, ln = struct.unpack_from('<II', ram, 24 + i*8)
    src = T/f'tc-{i}.in'; dst = T/f'tc-{i}.out'
    src.write_bytes(ram[off:off+ln])
    r = subprocess.run([tool, '-d', '--uefi', '-q', '-o', str(dst), str(src)], capture_output=True)
    if r.returncode != 0:
        print(f'  chunk {i}: TianoCompress -d failed'); bad += 1
        continue
    out += dst.read_bytes()
    src.unlink(); dst.unlink()
ref = Path('/mnt/e/新建文件夹 (2)/out/firstboot/ramdisk2.img').read_bytes()
print(f'TianoCompress -d: {count-bad}/{count} chunks decoded, total {len(out)} bytes')
print('TianoCompress round-trip == original FAT:', bytes(out) == ref)
PY
echo
echo "=== cleanup ==="
rm -rf "$T"
echo "FULL_REPLAY_DONE"
