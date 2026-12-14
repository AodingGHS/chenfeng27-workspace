#!/usr/bin/env bash
# P0-1: exercise verify.py against the real set and against disposable temp data.
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
O="$W/build-logs/p0-1"
exec >"$O/verify-test.log" 2>&1
cd "$W"
echo "test time: $(date -Iseconds)"
echo
echo "########## case 1: normal run (workspace) ##########"
python3 build-logs/p0-1/verify.py
echo "exit=$?"
echo
echo "########## case 2: temp copy with one byte flipped -> must be digest-mismatch ##########"
T=$(mktemp -d /tmp/p0-1-vt.XXXXXX)
mkdir -p "$T/out"
cp out/Mu-chenfeng-firstboot.img "$T/out/Mu-chenfeng-firstboot.img"
python3 - "$T/out/Mu-chenfeng-firstboot.img" <<'PY'
import sys
p = sys.argv[1]
data = bytearray(open(p, 'rb').read())
data[100] ^= 0xFF                      # flip one byte in the temp copy only
open(p, 'wb').write(data)
print('flipped byte 100 of the temp copy')
PY
python3 build-logs/p0-1/verify.py --root "$T" --only uefi-clean
echo "exit=$? (expect 1)"
echo
echo "########## case 3: temp copy truncated -> must be size-mismatch ##########"
cp out/Mu-chenfeng-firstboot.img "$T/out/Mu-chenfeng-firstboot.img"
truncate -s 1155071 "$T/out/Mu-chenfeng-firstboot.img"
python3 build-logs/p0-1/verify.py --root "$T" --only uefi-clean
echo "exit=$? (expect 1)"
echo
echo "########## case 4: temp copy missing -> must be missing ##########"
rm -f "$T/out/Mu-chenfeng-firstboot.img"
python3 build-logs/p0-1/verify.py --root "$T" --only uefi-clean
echo "exit=$? (expect 1)"
echo
echo "########## case 5: temp copy restored -> must pass again ##########"
cp out/Mu-chenfeng-firstboot.img "$T/out/Mu-chenfeng-firstboot.img"
python3 build-logs/p0-1/verify.py --root "$T" --only uefi-clean
echo "exit=$? (expect 0)"
echo
echo "########## originals untouched? ##########"
sha256sum out/Mu-chenfeng-firstboot.img
rm -rf "$T"
echo "VERIFY_TEST_DONE"
