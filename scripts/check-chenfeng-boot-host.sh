#!/usr/bin/env bash
# WSL host checks only. Never opens a phone or writes to a disk image.
set -eu
work="$(cd "$(dirname "$0")/.." && pwd)"
src="${UFS_SRC:-$HOME/chenfeng-local/drivers/NativeUfs}"
kit="${VR_SRC:-$HOME/UniXNU/out/chenfeng/tree/kits/VerifiedRoot}"
img="${1:-/mnt/c/cf/userdata.img}"
out="${UFS_OUT:-$work/build-logs/boot-audit-20261213}"
mkdir -p "$out"
exec >"$out/check.log" 2>&1
python3 "$work/scripts/verify-userdata-image.py" "$img"
cd "$src"
sha256sum NativeUfs.cpp RootQueue.h RootCommands.h RootLayout.h CompletionWait.h TransferPoll.h
flags=(-std=c++17 -fsanitize=address,undefined -g -pthread)
failed=0
run_case() {
  local name="$1" file="$2"
  shift 2
  echo "=== $name ==="
  local extra=() args=()
  case "$name" in
    RootLayout) args=("$img");;
    VerifiedTableCache) extra=("$out/verified_root.o" "-I$kit/include");;
  esac
  if g++ "${flags[@]}" -I"$src/tests" "$@" "$file" "${extra[@]}" -lcrypto -o "$out/$name" &&
     timeout 60 "$out/$name" "${args[@]}" >"$out/$name.log" 2>&1; then
    echo "PASS $name"
  else
    echo "FAIL $name"
    failed=1
  fi
}
for name in TransferPoll CompletionWait RootLayout RootDiagnostics RootPublication; do
  run_case "$name" "tests/$name.cpp"
done
# Host-only compatibility changes. Keep all driver code and test assertions intact.
echo 'Linux test copy: match UINT64_MAX type with uint64_t(0)'
sed 's/{0ULL,UINT64_MAX}/{uint64_t(0),UINT64_MAX}/' tests/RootWindowRead.cpp >"$out/RootWindowRead.cpp"
run_case RootWindowRead "$out/RootWindowRead.cpp"
echo 'Host bridge only: supply missing unsupported return code'
run_case RootCommands tests/RootCommands.cpp -DkIOReturnUnsupported=0xe00002c7U
if test -f tests/ChenfengM1.cpp; then
  run_case ChenfengM1 tests/ChenfengM1.cpp -DkIOReturnUnsupported=0xe00002c7U
fi
gcc -std=c11 -fsanitize=address,undefined -I"$kit/include" -c "$kit/src/verified_root.c" -o "$out/verified_root.o"
run_case VerifiedTableCache tests/VerifiedTableCache.cpp
exit "$failed"
