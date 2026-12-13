#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/adt-identity.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

F="$HOME/UniXNU-chenfeng/scripts/make-chenfeng-adt.py"
echo "== options and identity handling =="
grep -n "add_argument\|unique\|chip\|board\|identity\|amnm\|AMNM" "$F" | head -40
echo
echo "== d22ap identity tool =="
ls "$HOME/UniXNU-chenfeng/scripts" | grep -i identity
echo
echo "== does the payload ADT carry unique-chip-id / AMNM / board-id? =="
python3 - <<'EOF'
import pathlib
p = pathlib.Path.home()/"UniXNU/out/chenfeng/payload/stage/EFI/UniXNU/Payloads/kernel.macho.adt"
if not p.is_file():
    p = pathlib.Path("/tmp/tc.adt")
d = p.read_bytes()
for key in (b"unique-chip-id", b"AMNM", b"board-id", b"chip-id", b"chip-rev", b"security-domain", b"mix-n-match"):
    print(key.decode(), d.find(key))
EOF
echo "ADT_IDENTITY_DONE"
