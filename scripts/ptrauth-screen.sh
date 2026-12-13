#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/ptrauth-screen.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
cd "$W/ios27" 2>/dev/null || cd "/mnt/e/新建文件夹 (2)/ios27"
CLT=/opt/unixnu-linux/CommandLineTools/usr/bin/clang
echo "=== CommandLineTools clang ==="
ls -l "$CLT" 2>/dev/null
"$CLT" --version 2>&1 | head -3
echo
echo "=== test the 4-argument __ptrauth sample with it ==="
"$CLT" -target arm64e-apple-ios27.0 -c compiler_feature.cpp -o /tmp/cf-clt.o 2>&1 | head -6
echo "rc=$?"
[ -f /tmp/cf-clt.o ] && file /tmp/cf-clt.o
echo
echo "=== also test the 3-argument form as a control ==="
cat > /tmp/cf3.cpp <<'EOF'
struct H { void * __ptrauth(2, 1, 0) value; };
EOF
"$CLT" -target arm64e-apple-ios27.0 -c /tmp/cf3.cpp -o /tmp/cf3.o 2>&1 | head -4
echo "3arg rc=$?"
[ -f /tmp/cf3.o ] && file /tmp/cf3.o
echo
echo "=== list the whole CommandLineTools bin ==="
ls /opt/unixnu-linux/CommandLineTools/usr/bin | head -20
echo "PTRAUTH_SCREEN_DONE"
