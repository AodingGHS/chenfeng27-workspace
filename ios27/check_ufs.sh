#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p config-check
base="$HOME/chenfeng-local/ios27"
xnu="$base/xnu"
storage="$base/IOStorageFamily"
test "$(git -C "$xnu" rev-parse HEAD)" = ac9718fb1af618d5ce8678d0dc6e8a58f252216f
test "$(git -C "$storage" rev-parse HEAD)" = 7edb88fbae296fb7c8ce2f64e115e116e566d51c
out=$(mktemp -d "$base/ufs.XXXXXXXX")
mkdir -p "$out/IOKit"
ln -s "$storage" "$out/IOKit/storage"
exec > >(tee config-check/ufs-compile.log) 2>&1
echo "$out"
mkdir -p "$out/mach"
migcom=/opt/unixnu-linux/CommandLineTools/usr/libexec/migcom
for name in clock clock_priv clock_reply_server exc_server host_priv host_security mach_exc_server mach_host mach_port notify_server processor processor_set semaphore task thread_act vm_map upl mach_vm; do
  stem=${name%_server}
  opts=(-DKERNEL_USER=1)
  headers=(-header "$out/mach/$name.h" -sheader /dev/null)
  if [[ "$name" != "$stem" ]]; then
    opts=(-DKERNEL_SERVER=1)
    headers=(-sheader "$out/mach/$name.h" -header /dev/null)
  fi
  clang -target arm64e-apple-ios27.0 -E -x c -DKERNEL -DPRIVATE -DXNU_KERNEL_PRIVATE=1 -DKERNEL_PRIVATE "${opts[@]}" -I"$xnu"/{osfmk,bsd,libkern,EXTERNAL_HEADERS} "$xnu/osfmk/mach/$stem.defs" > "$out/$name.i"
  "$migcom" -user /dev/null -server /dev/null "${headers[@]}" < "$out/$name.i"
  test -s "$out/mach/$name.h"
done
mkdir -p "$out/DriverKit"
(cd "$xnu" && git archive HEAD pexpert/pexpert/arm64/board_config.h osfmk/arm64/proc_reg.h | tar -x -C "$out")
(cd "$out" && git apply --include="pexpert/pexpert/arm64/*.h" --include="osfmk/arm64/proc_reg.h" "$HOME/UniXNU/patches/xnu-12377/bcm2837-machine-config.patch")
mkdir -p "$out/usr/local/libexec" "$out/sys"
# AvailabilityVersions 157.2 (commit 149b1777f3e8c2133042d8e188f72e3adf6a7110), installed at a
# stable path. The tool resolves availability.dsl next to argv[0], so both files are copied rather
# than symlinked. The project's older cached tool is kept untouched for comparison.
cp -f "$HOME/chenfeng-local/ios27/availability-157.2/availability.pl" "$out/usr/local/libexec/availability.pl"
cp -f "$HOME/chenfeng-local/ios27/availability-157.2/availability" "$out/usr/local/libexec/availability"
cp -f "$HOME/chenfeng-local/ios27/availability-157.2/availability.dsl" "$out/usr/local/libexec/availability.dsl"
chmod +x "$out/usr/local/libexec/availability.pl" "$out/usr/local/libexec/availability"
"$out/usr/local/libexec/availability.pl" --ios > "$out/versions"
test -s "$out/versions"
bash "$xnu/bsd/sys/make_posix_availability.sh" "$out/sys/_posix_availability.h"
bash "$xnu/bsd/sys/make_symbol_aliasing.sh" "$out" "$out/sys/_symbol_aliasing.h"
iig=/opt/unixnu-linux/XcodeDefault.xctoolchain/usr/bin/iig
for def in "$xnu"/iokit/DriverKit/*.iig; do
  name=$(basename "$def" .iig)
  "$iig" --def "$def" --header "$out/DriverKit/$name.h" --impl "$out/$name.cpp" -- -I"$out" -I"$xnu"/{iokit,osfmk,bsd} -ffreestanding -isystem "$(clang -print-resource-dir)/include" -idirafter "$xnu/EXTERNAL_HEADERS" -I"$HOME/UniXNU/scripts/linux" -x c++ -std=gnu++2b -D__IIG=1 -DDRIVERKIT_PRIVATE=1 -DPRIVATE_WIFI_ONLY=1
done
ln -s "$xnu/EXTERNAL_HEADERS/stdint.h" "$out/stdint.h"
# The diagnostic driver uses no BSD sys/param.h API. Keep the original tree intact.
src=../chenfeng-m1/NativeUfs
test "$(grep -Fxc '#include <sys/param.h>' "$src/NativeUfs.cpp")" = 1
# Preserve the retained object's lifetime without function-local C++ guard initialization.
python3 - "$src/NativeUfs.cpp" "$out/NativeUfs.cpp" <<'PY'
from pathlib import Path
import sys
src, dest = map(Path,sys.argv[1:])
s = src.read_text().replace('#include <sys/param.h>', '')
local = '    static OSSharedPtr<IOMemoryMap> extraMap;'
anchor = 'static uintptr_t mapPhys ('
assert s.count(local)==1 and s.count(anchor)==1
s = s.replace(local, '    // extraMap is retained at file scope.').replace(anchor, local.strip()+'\n'+anchor)
dest.write_text(s)
PY
/opt/unixnu-linux/llvm/bin/clang-24 --driver-mode=g++ -I"$out/pexpert" -I"$out/osfmk" -DARM64_BOARD_CONFIG_BCM2837 -DARM64 -D__ARM64__ -DPRIVATE -DIOKIT_KERNEL_PRIVATE -DDRIVER_PRIVATE -DXNU_KERNEL_PRIVATE -fptrauth-function-pointer-type-discrimination -mllvm -disable-atexit-based-global-dtor-lowering -fapple-kext -fsized-deallocation -target arm64e-apple-ios27.0 -std=gnu++2b -DKERNEL=1 -DKERNEL_PRIVATE=1 -DNATIVE_VERIFIED_BLOCK=1 -DNATIVE_VERIFIED_BLOCK_MULTI_POLICY=1 -I"$HOME/UniXNU/kits/VerifiedRoot/include" -I"$HOME/UniXNU/drivers/VirtioMmioBlock" -DCHENFENG_HANDOFF_ONLY=1 -I"$out" -I"$xnu"/{iokit,libkern,pexpert,osfmk,bsd} -idirafter "$xnu/EXTERNAL_HEADERS" -I"$HOME/UniXNU/scripts/linux" -nostdinc -isystem "$(/opt/unixnu-linux/llvm/bin/clang-24 -print-resource-dir)/include" -I"$xnu/osfmk/libsa" -ffreestanding -fno-rtti -fno-exceptions -fblocks -O2 -I"$src" -c "$out/NativeUfs.cpp" -o "$out/NativeUfs.o"
file "$out/NativeUfs.o" | grep arm64e
grep -aFq "CFUM missing diagnostic flag" "$out/NativeUfs.o"
grep -aFq "CFUM v1" "$out/NativeUfs.o"
llvm-nm -u "$out/NativeUfs.o" > "$out/undefined.txt"
if grep -E "__cxa_guard|__cxa_atexit" "$out/undefined.txt"; then exit 1; fi
llvm-ar rcs "$out/libChenfengUfsDiag.a" "$out/NativeUfs.o"
llvm-ar t "$out/libChenfengUfsDiag.a" | grep -Fx NativeUfs.o
cp "$out/libChenfengUfsDiag.a" "$out/undefined.txt" config-check/
(cd config-check && sha256sum libChenfengUfsDiag.a > ufs.sha256 && sha256sum -c ufs.sha256)
