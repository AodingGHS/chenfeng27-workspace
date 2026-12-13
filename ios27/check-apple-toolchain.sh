#!/usr/bin/env bash
# Validate an exported Apple toolchain (compiler-toolchain.tar.zst -> TOOLCHAIN) before any build.
# Usage: bash ios27/check-apple-toolchain.sh /path/to/TOOLCHAIN [/path/to/SDK]
set -uo pipefail
W="/mnt/e/新建文件夹 (2)"
TC="${1:-}"
SDK="${2:-}"
fail=0

note() { printf '%s\n' "$*"; }
check() { if "$@" >/dev/null 2>&1; then note "  ok   : $*"; else note "  MISS : $*"; fail=1; fi; }

if [ -z "$TC" ] || [ ! -d "$TC" ]; then
  note "usage: bash ios27/check-apple-toolchain.sh <TOOLCHAIN dir> [SDK dir]"
  note "TOOLCHAIN is the directory produced by extracting compiler-toolchain.tar.zst (contains bin/ and lib/)."
  exit 2
fi

note "== toolchain: $TC =="
CLANG="$TC/bin/clang"
CLANGXX="$TC/bin/clang++"
[ -x "$CLANG" ] || CLANG=$(command -v clang || true)
[ -x "$CLANGXX" ] || CLANGXX=$(command -v clang++ || true)

note "-- version --"
"$CLANGXX" --version 2>&1 | head -3

note "-- required tools --"
for tool in clang clang++ ld ld64 iig migcom libtool nm lipo; do
  if [ -x "$TC/bin/$tool" ]; then note "  ok   : bin/$tool"; else note "  MISS : bin/$tool"; fail=1; fi
done

note "-- builtins that xnu's kalloc.h needs --"
cat > /tmp/tc-builtin.cpp <<'EOF'
struct foo { int a; };
__builtin_xnu_type_summary(foo);
int x;
EOF
if "$CLANGXX" -target arm64e-apple-ios27.0 -fsyntax-only /tmp/tc-builtin.cpp >/dev/null 2>&1; then
  note "  ok   : __builtin_xnu_type_summary accepted"
else
  note "  FAIL : __builtin_xnu_type_summary missing (this is the Linux clang patch, Xcode clang has it)"
  fail=1
fi

note "-- four-argument __ptrauth (the arm64e blocker) --"
if "$CLANGXX" -target arm64e-apple-ios27.0 -c "$W/ios27/compiler_feature.cpp" -o /tmp/tc-ptrauth.o 2>/tmp/tc-ptrauth.err; then
  note "  ok   : compiler_feature.cpp compiled"
  file /tmp/tc-ptrauth.o | sed 's/^/         /'
else
  note "  FAIL : $(head -1 /tmp/tc-ptrauth.err)"
  fail=1
fi

note "-- a real kernel header that uses the macro --"
TMP=$(mktemp -d /tmp/tc-tu.XXXXXX)
cat > "$TMP/t.cpp" <<'EOF'
#include <sys/ucred.h>
#include <kern/task.h>
#include <ipc/ipc_port.h>
int probe(void) { return 0; }
EOF
X="$HOME/chenfeng-local/ios27/xnu"
if "$CLANGXX" -target arm64e-apple-ios27.0 -std=gnu++2b -DKERNEL=1 -DKERNEL_PRIVATE=1 \
     -DXNU_KERNEL_PRIVATE=1 -DPRIVATE -DARM64 -D__ARM64__ -fapple-kext -fno-rtti -fno-exceptions \
     -ffreestanding -I"$X/osfmk" -I"$X/bsd" -I"$X/libkern" -I"$X/pexpert" -I"$X/iokit" \
     -I"$X/EXTERNAL_HEADERS" -c "$TMP/t.cpp" -o "$TMP/t.o" 2>/tmp/tc-tu.err; then
  note "  ok   : ucred.h + task.h + ipc_port.h compiled for arm64e"
else
  note "  FAIL : $(head -3 /tmp/tc-tu.err | sed 's/^/         /')"
  fail=1
fi

if [ -n "$SDK" ]; then
  note "-- SDK: $SDK --"
  for d in System/Library/Frameworks/IOKit.framework usr/include; do
    if [ -e "$SDK/$d" ]; then note "  ok   : $d"; else note "  MISS : $d"; fail=1; fi
  done
fi

if [ "$fail" -eq 0 ]; then
  note "RESULT: toolchain is usable for arm64e kernel compilation"
else
  note "RESULT: toolchain is incomplete (see MISS/FAIL above)"
fi
exit "$fail"
