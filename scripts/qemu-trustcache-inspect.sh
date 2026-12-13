#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/qemu-trustcache-inspect.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

Q="$HOME/UniXNU/out/qemu/payload/payload.img"
ls -l "$Q" 2>/dev/null
rm -f /tmp/q-tc
MTOOLS_SKIP_CHECK=1 mcopy -i "$Q" ::/EFI/UniXNU/Payloads/kernel.macho.trustcache /tmp/q-tc 2>/dev/null
ls -l /tmp/q-tc 2>/dev/null
python3 - <<'EOF'
import pathlib, struct
p = pathlib.Path("/tmp/q-tc")
if p.is_file():
    d = p.read_bytes()
    print("size", len(d), "head", d[:24].hex())
    print("first u32", struct.unpack_from("<I", d, 0)[0])
else:
    print("no qemu payload trustcache")
EOF
echo
echo "== ipsw fetch handling of trustcache =="
grep -rn "trustcache" "$HOME/UniXNU/scripts/unixnu/ipsw.py" 2>/dev/null | head -10
echo "QEMU_TRUSTCACHE_INSPECT_DONE"
