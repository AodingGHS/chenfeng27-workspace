#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
xnu="$HOME/chenfeng-local/ios27/xnu"
test "$(git -C "$xnu" rev-parse HEAD)" = ac9718fb1af618d5ce8678d0dc6e8a58f252216f
out=$(mktemp -d "$HOME/chenfeng-local/ios27/handoff.XXXXXXXX")
exec > >(tee "$out/log") 2>&1
echo "$out"
cat > "$out/Base.h" <<'END'
using UINT16=uint16_t; using UINT32=uint32_t; using UINT64=uint64_t; using CHAR8=char;
#define STATIC_ASSERT static_assert
#define OFFSET_OF __builtin_offsetof
END
flags=(-std=c++17 -I"$out" -I../chenfeng-handoff/DarwinBootPkg/Driver -I"$xnu/pexpert")
clang++ "${flags[@]}" -target arm64e-apple-ios27.0 -I"$xnu/bsd" -I"$xnu/osfmk" -I"$xnu/libkern" -I"$xnu/EXTERNAL_HEADERS" -DKERNEL=1 -ffreestanding -fno-exceptions -fno-rtti -O2 -c handoff.cpp -o "$out/handoff.o"
file "$out/handoff.o" | grep arm64e
llvm-nm "$out/handoff.o" | grep ' T _cf27'
g++ "${flags[@]}" -DHOST_TEST -fsanitize=address,undefined handoff.cpp -o "$out/test"
"$out/test"
g++ -std=c++17 -fsanitize=address,undefined ../chenfeng-handoff/test-map.cpp -o "$out/map"
"$out/map"
