#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/mixnmatch2.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

X="$HOME/UniXNU/out/chenfeng/tree/.cache/xnu-work"
echo "== search for mix in the whole xnu work tree (sources only) =="
grep -rn -i "mix.n.match\|mixnmatch" "$X" --include=*.c --include=*.h --include=*.cpp --include=*.s 2>/dev/null | head -20
echo
echo "== ExTERNAL img4 runtime declarations =="
sed -n '100,140p' "$X/EXTERNAL_HEADERS/img4/runtime.h" 2>/dev/null
echo
echo "== who calls img4_chip_get_allow_mix_n_match =="
grep -rn "allow_mix_n_match" "$X" 2>/dev/null | head -10
echo "MIXNMATCH2_DONE"
