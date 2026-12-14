#!/usr/bin/env bash
# P0-2: exercise verify.py against the real baseline and against disposable temp data.
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
O="$W/build-logs/p0-2"
exec >"$O/verify-test.log" 2>&1
cd "$W"
echo "test time: $(date -Iseconds)"
echo
echo "########## case 1: real baseline ##########"
python3 build-logs/p0-2/verify.py
echo "exit=$?"
echo
echo "########## case 2: temp vendor_boot with one ramdisk byte flipped (digest + embedded mismatch) ##########"
T=$(mktemp -d /tmp/p0-2-vt.XXXXXX)
mkdir -p "$T/out"
cp out/vendor_boot-chenfeng.img out/chenfeng-payload.img "$T/out/"
python3 - "$T/out/vendor_boot-chenfeng.img" <<'PY'
import sys
p = sys.argv[1]
d = bytearray(open(p, 'rb').read())
d[4096 + 4096] ^= 0xFF          # a byte inside the ramdisk, temp copy only
open(p, 'wb').write(d)
print('flipped a ramdisk byte in the temp vendor_boot')
PY
python3 build-logs/p0-2/verify.py --root "$T"
echo "exit=$? (expect 1)"
echo
echo "########## case 3: temp payload with the real title line corrupted ##########"
cp out/vendor_boot-chenfeng.img out/chenfeng-payload.img "$T/out/"
python3 - "$T/out/chenfeng-payload.img" <<'PY'
import sys
p = sys.argv[1]
d = bytearray(open(p, 'rb').read())
needle = b'title = "CHENFENG-TEST"'
i = d.find(needle)
assert i > 0, 'title line not found'
d[i + len('title = "') : i + len('title = "') + 6] = b'XXXXXX'   # corrupt the real title value
open(p, 'wb').write(d)
print('corrupted the title = "CHENFENG-TEST" value (comment copy left intact)')
PY
python3 build-logs/p0-2/verify.py --root "$T"
echo "exit=$? (expect 1)"
echo
echo "########## case 4: temp payload missing ##########"
rm -f "$T/out/chenfeng-payload.img"
python3 build-logs/p0-2/verify.py --root "$T"
echo "exit=$? (expect 1)"
echo
echo "########## case 5: originals untouched ##########"
sha256sum out/Mu-chenfeng-diag.img out/vendor_boot-chenfeng.img out/chenfeng-payload.img
rm -rf "$T"
echo "VERIFY_TEST_DONE"
