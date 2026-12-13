#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/ptrauth-real-tu.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
X="$HOME/chenfeng-local/ios27/xnu"
CLANG=/opt/unixnu-linux/llvm/bin/clang-24
TMP=$(mktemp -d /tmp/ptrauth-tu.XXXXXX)
cat > "$TMP/t.cpp" <<'EOF'
#include <sys/ucred.h>
#include <kern/task.h>
#include <ipc/ipc_port.h>
int probe(void) { return 0; }
EOF
echo "=== compile a real kernel TU that uses OS_PTRAUTH_SIGNED_PTR_AUTH_NULL (arm64e) ==="
"$CLANG" --driver-mode=g++ -target arm64e-apple-ios27.0 -std=gnu++2b \
  -DKERNEL=1 -DKERNEL_PRIVATE=1 -DXNU_KERNEL_PRIVATE=1 -DPRIVATE -DARM64 -D__ARM64__ \
  -fapple-kext -fno-rtti -fno-exceptions -ffreestanding -nostdinc \
  -isystem "$("$CLANG" -print-resource-dir)/include" \
  -I"$X/osfmk" -I"$X/bsd" -I"$X/libkern" -I"$X/pexpert" -I"$X/iokit" -I"$X/EXTERNAL_HEADERS" \
  -idirafter "$X/EXTERNAL_HEADERS" \
  -c "$TMP/t.cpp" -o "$TMP/t.o" 2>&1 | head -25
echo "rc=$?"
echo
echo "=== same file with the 3-argument compatibility patch in a copy of the two headers ==="
cp -a "$X" "$TMP/xnu-patched" 2>/dev/null
sed -i 's/__ptrauth(ptrauth_key_process_independent_data, 1, ptrauth_string_discriminator(type), "authenticates-null-values")/__ptrauth(ptrauth_key_process_independent_data, 1, ptrauth_string_discriminator(type))/' \
  "$TMP/xnu-patched/libkern/os/base.h" "$TMP/xnu-patched/iokit/IOKit/IOCircularDataQueueImplementation.h"
XP="$TMP/xnu-patched"
"$CLANG" --driver-mode=g++ -target arm64e-apple-ios27.0 -std=gnu++2b \
  -DKERNEL=1 -DKERNEL_PRIVATE=1 -DXNU_KERNEL_PRIVATE=1 -DPRIVATE -DARM64 -D__ARM64__ \
  -fapple-kext -fno-rtti -fno-exceptions -ffreestanding -nostdinc \
  -isystem "$("$CLANG" -print-resource-dir)/include" \
  -I"$XP/osfmk" -I"$XP/bsd" -I"$XP/libkern" -I"$XP/pexpert" -I"$XP/iokit" -I"$XP/EXTERNAL_HEADERS" \
  -idirafter "$XP/EXTERNAL_HEADERS" \
  -c "$TMP/t.cpp" -o "$TMP/t2.o" 2>&1 | head -20
echo "rc=$?"
[ -f "$TMP/t2.o" ] && file "$TMP/t2.o"
echo
echo "temp dir: $TMP"
echo "PTRAUTH_REAL_TU_DONE"
