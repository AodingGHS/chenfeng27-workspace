#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/trustcache-check.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

DEV="$HOME/UniXNU-chenfeng"
echo "== chenfeng board: trust cache / ipsw fetch =="
grep -n -i "trust\|fetch\|dmg" "$DEV/board.toml" | head -20
echo
echo "== qemu board for comparison =="
grep -n -i "trust\|fetch" "$HOME/UniXNU-qemu/board.toml" | head -20
echo
echo "== ipsw cache contents =="
ls -l "$HOME/UniXNU/out/ipsw/20H392/" | grep -i trust
echo
echo "== does the payload ADT carry a TrustCache memory-map entry? =="
python3 - <<'EOF'
import pathlib
for p in (pathlib.Path.home()/"UniXNU/out/chenfeng/payload/stage/EFI/UniXNU/Payloads/kernel.macho.adt",
          pathlib.Path.home()/"qemu-esp/EFI/UniXNU/Payloads/kernel.macho.adt"):
    if p.is_file():
        data = p.read_bytes()
        print(p, len(data), "TrustCache:", data.find(b"TrustCache"), "RAMDisk:", data.find(b"RAMDisk"))
EOF
echo "TRUSTCACHE_CHECK_DONE"
