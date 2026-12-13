#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/swift-test.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
D="$HOME/chenfeng-local/toolchains"
cd "$D" || exit 1
if [ ! -d swift-6.1.2 ]; then
  echo "=== extract (this takes a minute) ==="
  tar xzf swift-6.1.2.tar.gz
  rc=$?
  echo "tar rc=$rc"
  ls -d swift-6.1.2-RELEASE-ubuntu24.04 2>/dev/null && mv swift-6.1.2-RELEASE-ubuntu24.04 swift-6.1.2
fi
ls -d "$D"/swift-6.1.2* 2>/dev/null
CLANG="$D/swift-6.1.2/usr/bin/clang++"
ls -l "$CLANG" 2>/dev/null || { echo "no clang++ in the toolchain"; ls "$D/swift-6.1.2/usr/bin" 2>/dev/null | head -20; exit 1; }
echo
echo "=== version ==="
"$CLANG" --version 2>&1 | head -3
echo
echo "=== compiler_feature.cpp (4-argument __ptrauth) ==="
"$CLANG" -target arm64e-apple-ios27.0 -c "$W/ios27/compiler_feature.cpp" -o /tmp/cf-swift.o 2>&1 | head -8
echo "rc=$?"
[ -f /tmp/cf-swift.o ] && file /tmp/cf-swift.o
echo
echo "=== __has_feature(ptrauth_calls) under arm64e ==="
cat > /tmp/pf.cpp <<'EOF'
#if __has_feature(ptrauth_calls)
#error PTRAUTH_CALLS_ON
#endif
int x;
EOF
"$CLANG" -target arm64e-apple-ios27.0 -c /tmp/pf.cpp -o /tmp/pf.o 2>&1 | head -3
echo
echo "=== also try clang (C mode) and compile the flag set used by the project ==="
"$D/swift-6.1.2/usr/bin/clang" -target arm64e-apple-ios27.0 -fptrauth-function-pointer-type-discrimination \
  -fptrauth-vtable-pointer-address-discrimination -fptrauth-vtable-pointer-type-discrimination \
  -c "$W/ios27/compiler_feature.cpp" -o /tmp/cf-swift2.o 2>&1 | head -8
echo "rc=$?"
[ -f /tmp/cf-swift2.o ] && file /tmp/cf-swift2.o
echo "SWIFT_TEST_DONE"
