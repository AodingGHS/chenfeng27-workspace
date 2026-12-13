#!/usr/bin/env bash
# Diagnostic only. Does not call adb or fastboot.
set -euo pipefail
export LANG=C.UTF-8
W="$(cd "$(dirname "$0")/.." && pwd)"
L="$W/build-logs/chenfeng-handoff"
mkdir -p "$L"
exec >"$L/build.log" 2>&1
trap 'echo "FAILED line $LINENO"' ERR
export PATH="/opt/unixnu-linux/bin:$PATH"
export UNIXNU_TOOLCHAIN=/opt/unixnu-linux UNIXNU_UEFI="$HOME/mu-silicium"
cd "$HOME/UniXNU"
exec 9>out/chenfeng/.m1-build.lock
flock -n 9
run=$(mktemp -d "$HOME/chenfeng-local/m1-check.XXXXXXXX")
echo "build inputs: $run"
dev="$run/device"
cp -a "$HOME/UniXNU-chenfeng" "$dev"
cp "$W/chenfeng-handoff/make-chenfeng-adt.py" "$dev/scripts/"
mkdir "$run/drivers"
for path in "$HOME"/chenfeng-local/drivers/*; do
  if [[ "${path##*/}" != NativeUfs ]]; then ln -s "$path" "$run/drivers/"; fi
done
cp -r "$W/chenfeng-m1/NativeUfs" "$run/drivers/"
export M1_DRIVER="$run/drivers/NativeUfs"
python3 - "$dev" "$M1_DRIVER" <<'PY'
import sys, pathlib, re, tomllib
dev, src=map(pathlib.Path,sys.argv[1:])
# This particular image must stop before mapping even if its command line is lost.
p=src/'NativeUfs.cpp'
s=p.read_text()
p.write_text('#define CHENFENG_HANDOFF_ONLY 1\n'+s)
p=dev/'board.toml'
s=p.read_text()
s=re.sub(r'^  "(native-ufs-[^"]*|pmgr=[^"]*|cpus=[^"]*)",\n','',s,flags=re.M)
s=re.sub(r'^entry_probe_[^\n]*\n','',s,flags=re.M)
args=['cpus=1','pmgr=2','native-ufs-root=1','native-ufs-wait=3','native-ufs-handoff=1','native-ufs-panic=1']
s=s.replace('kernel_args = [\n','kernel_args = [\n'+''.join(f'  "{v}",\n' for v in args),1)
s=s.replace('panic_screen = false','panic_screen = true')
s=s.replace('"build-native-ufs.sh"','"build-m1-ufs.sh"')
board=tomllib.loads(s)
assert 'build-m1-ufs.sh' in board['kernel']['archives']
assert board['payload']['kernel_args'][:len(args)]==args and board['payload']['panic_screen']
p.write_text(s)
PY
cat >"$dev/scripts/build-m1-ufs.sh" <<'SH'
#!/usr/bin/env bash
set -eu
root="$(cd "$(dirname "$0")/.." && pwd)"
dest="$root/drivers/NativeUfs"
if ! test -e "$dest"; then
  ln -s "$M1_DRIVER" "$dest"
  trap 'if [[ "$(readlink "$dest")" == "$M1_DRIVER" ]]; then unlink "$dest"; fi' EXIT
fi
cmp "$dest/NativeUfs.cpp" "$M1_DRIVER/NativeUfs.cpp"
bash "$root/scripts/build-native-ufs.sh"
grep -aFq "CFUM missing diagnostic flag" "$root/build/sheng-ufs/libShengUfs.a"
SH
chmod +x "$dev/scripts/build-m1-ufs.sh"
cp "$dev/board.toml" "$L/m1-board.toml"
sha256sum "$M1_DRIVER/NativeUfs.cpp" "$M1_DRIVER/"*.h >"$L/source.sha256"
kc="$PWD/out/ipsw/21H461/kernelcache.decompressed"
target="$PWD/out/chenfeng"
unset CHENFENG_PMGR_FULL
./unixnu defconfig chenfeng_defconfig -D "$dev"
for pass in 1 2; do
  if [[ $pass == 2 ]]; then export CHENFENG_PMGR_FULL=1; fi
  echo "kernel pass $pass"
  ./unixnu build kernel -D "$dev" --local-drivers "$run/drivers" --kernelcache "$kc" --skip-preflight -j 16 >"$L/kernel-$pass.log" 2>&1
  grep -aFq "CFUM missing diagnostic flag" "$target/kernel/kernel.macho"
done
echo "payload"
./unixnu build payload -D "$dev" --uefi "$UNIXNU_UEFI" --trust-cache "$W/out/ipad-trust.bundle" -j 16 >"$L/payload.log" 2>&1
payload="$target/payload/payload.img"
img="$run/m1-check.img"
./unixnu vendor_boot -D "$dev" --stock "$W/out/vendor_boot.img" --ramdisk "$payload" --ramdisk-addr 0x2000000 -o "$img"
cp "$target/payload/payload.json" "$L/payload-record.json"
python3 "$W/scripts/check-chenfeng-packed.py" "$img" "$L/payload-record.json" "$L/m1-board.toml" >"$L/packed.log"
python3 "$W/scripts/verify-chenfeng-handoff.py" "$img" "$payload" "$target/kernel/kernel.macho" | tee "$L/verification.log"
echo "PASS handoff diagnostic build"
