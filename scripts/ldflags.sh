#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/ldflags.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

T="$HOME/UniXNU/out/chenfeng/tree/scripts"
echo "== linker knobs in build-xnu-4k-baseline.sh =="
grep -n "LDFLAGS\|EXTRA_MAKE_ARGS\|__KERNEL_LDFLAGS\|undefined" "$T/build-xnu-4k-baseline.sh" | head -30
echo
echo "== line 600-620 (CRYPTO_ARCHIVE area) =="
sed -n '595,625p' "$T/build-xnu-4k-baseline.sh"
echo
echo "== KERNEL_EXTRA_ARCHIVES mentions =="
grep -rn "KERNEL_EXTRA_ARCHIVES" "$T/build-xnu-4k-baseline.sh" | head -10
echo "LDFLAGS_DONE"
