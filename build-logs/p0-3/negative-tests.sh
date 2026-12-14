#!/usr/bin/env bash
# P0-3 negative tests with correctly captured exit codes (no pipe swallowing).
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
O="$W/build-logs/p0-3"
LOG="$O/negative-tests.log"
exec >"$LOG" 2>&1
T="$O/tmp-neg"
rm -rf "$T"; mkdir -p "$T"
echo "negative tests at $(date -Iseconds)"
echo
echo "=== extract the real packed ramdisk ==="
python3 - "$T" <<'PY'
import struct, sys
from pathlib import Path
W = Path('/mnt/e/新建文件夹 (2)')
T = Path(sys.argv[1])
d = (W/'out/vendor_boot-chenfeng27-firstboot.img').read_bytes()
ver, page = struct.unpack_from('<2I', d, 8)
addr, size = struct.unpack_from('<2I', d, 20)
(T/'real.ramdisk').write_bytes(d[page:page+size])
print('packed ramdisk:', size, 'addr:', hex(addr))
PY

echo
echo "=== prepare negative copies ==="
python3 - "$T" <<'PY'
import struct, sys
from pathlib import Path
T = Path(sys.argv[1])
ram = bytearray((T/'real.ramdisk').read_bytes())
(T/'neg-truncated.ramdisk').write_bytes(ram[:len(ram)-100])
bad = bytearray(ram); struct.pack_into('<I', bad, 24 + 5*8, len(ram) + 1)
(T/'neg-offset.ramdisk').write_bytes(bad)
bad2 = bytearray(ram)
off, ln = struct.unpack_from('<II', bad2, 24 + 3*8)
for i in range(min(16, ln)): bad2[off+i] ^= 0xFF
(T/'neg-corrupt.ramdisk').write_bytes(bad2)
bad3 = bytearray(ram); struct.pack_into('<Q', bad3, 8, 94286848 - 1024)
(T/'neg-logical.ramdisk').write_bytes(bad3)
print('4 copies written')
PY

REF="out/firstboot/ramdisk2.img"
run_case() {
  local name="$1" expect="$2"
  "$O/host_replay" "$T/$name.ramdisk" "$T/$name.out" "$REF" > "$T/$name.log" 2>&1
  local rc=$?
  echo "--- $name: exit=$rc (expect non-zero: $expect)"
  tail -2 "$T/$name.log"
}
echo
echo "=== readonly sanity: the real packed stream must still pass ==="
"$O/host_replay" "$T/real.ramdisk" "$T/real.out" "$REF" > "$T/real.log" 2>&1
echo "real: exit=$? (expect 0)"
tail -1 "$T/real.log"
echo
echo "=== negative cases ==="
run_case neg-truncated non-zero
run_case neg-offset non-zero
run_case neg-corrupt non-zero
run_case neg-logical non-zero
echo
echo "=== summary ==="
fail=0
for n in neg-truncated neg-offset neg-corrupt neg-logical; do
  "$O/host_replay" "$T/$n.ramdisk" "$T/$n.out2" "$REF" >/dev/null 2>&1 || fail=$((fail+1))
done
echo "negative cases returning non-zero: $fail/4"
rm -rf "$T"
echo "NEGATIVE_TESTS_DONE"
