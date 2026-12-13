#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/compare-trustcache.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

echo "== chenfeng payload trust cache header =="
python3 - <<'EOF'
import pathlib, struct
p = pathlib.Path.home()/"UniXNU/out/chenfeng/payload/stage/EFI/UniXNU/Payloads/kernel.macho.trustcache"
if not p.is_file():
    print("missing", p)
else:
    d = p.read_bytes()
    print("size", len(d), "head", d[:32].hex())
    print("first u32", struct.unpack_from("<I", d, 0)[0])
EOF
echo
echo "== qemu payload trust cache header (reference) =="
for f in "$HOME"/UniXNU/out/qemu/payload/stage/EFI/UniXNU/Payloads/*.trustcache; do
  [ -f "$f" ] && { echo "-- $f"; python3 - "$f" <<'EOF'
import sys, struct, pathlib
d = pathlib.Path(sys.argv[1]).read_bytes()
print("size", len(d), "head", d[:32].hex())
print("first u32", struct.unpack_from("<I", d, 0)[0])
EOF
  }
done
echo
echo "== ipsw trust cache raw header (chenfeng) =="
head -c 32 "$HOME/UniXNU/out/ipsw/20H392/087-86698-044.dmg.trustcache" | xxd | head -2
echo "COMPARE_TRUSTCACHE_DONE"
