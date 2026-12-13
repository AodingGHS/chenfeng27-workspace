#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/fips-search.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

cd "$HOME/UniXNU" || exit 1
echo "== fips / post references in the UniXNU tree =="
grep -rn "fipspost\|POST Failed\|fips_mode" --include=*.py --include=*.sh --include=*.toml --include=*.md . 2>/dev/null | head -20
echo
echo "== corecrypto source location per the build recipe =="
grep -n "source\|SRC\|clone\|dir" "$HOME/UniXNU/scripts/build-corecrypto-14.py" | head -20
echo
echo "== where cc_kext_random lives =="
grep -rln "cc_kext_random_generate" "$HOME/UniXNU" 2>/dev/null | grep -v "/out/" | head -5
echo "FIPS_SEARCH_DONE"
