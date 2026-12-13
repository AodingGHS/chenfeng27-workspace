#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/mixnmatch.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

T="$HOME/UniXNU/out/chenfeng/tree"
echo "== ADT tools: any mix property? =="
grep -rn -i "mix" "$T/scripts/make-qemu-adt.py" "$HOME/UniXNU-chenfeng/scripts/make-chenfeng-adt.py" 2>/dev/null | head -10
echo
echo "== kernel sources mentioning mix-n-match =="
grep -rn -i "mix.n.match\|mixnmatch\|mxnmatch" "$T/.cache/xnu-work" 2>/dev/null | head -10
echo
echo "== AMFI kext strings? (search the prelinked image) =="
python3 - <<'EOF'
import pathlib, re
p = pathlib.Path.home() / "UniXNU/out/chenfeng/kernel/kernel.macho"
d = p.read_bytes()
for needle in (b"mix-n-match", b"mix_n_match", b"MixNMatch", b"amfi-mix"):
    at = d.find(needle)
    print(needle.decode(), "->", at)
EOF
echo "MIXNMATCH_DONE"
