#!/usr/bin/env bash
set -euo pipefail
out="$HOME/chenfeng-local/ios27/kernel-check"
cd "$HOME/chenfeng-local/ios27/xnu"
test "$(git rev-parse HEAD)" = ac9718fb1af618d5ce8678d0dc6e8a58f252216f
git diff --quiet HEAD -- osfmk pexpert bsd libkern
mkdir -p "$out"
clang --version | head -1
for f in osfmk/arm64/WKdm{Compress_4k,Compress_16k,Data,Decompress_4k,Decompress_16k}.s; do
  obj="$out/${f##*/}.o"
  clang -target arm64e-apple-ios27.0 -DKERNEL=1 -DKERNEL_PRIVATE=1 -DXNU_KERNEL_PRIVATE=1 -x assembler-with-cpp -Iosfmk -Ilibkern -Ibsd -Ipexpert -c "$f" -o "$obj"
  file "$obj" | grep 'arm64e'
  llvm-nm "$obj" | grep -E ' [TS] (_WKdm_|_hashLookupTable)'
done
