#!/usr/bin/env bash
set -eo pipefail
w="$(cd "$(dirname "$0")/.." && pwd)"
variant=handoff
if [[ "${IOS27_PROBE:-0}" == 1 ]]; then variant=ios27-cpu; fi
l="$w/build-logs/chenfeng-$variant"
mkdir -p "$l"
exec >"$l/uefi.log" 2>&1
export UNIXNU_REPO="${1:-$(mktemp -d "$HOME/chenfeng-local/handoff.XXXXXXXX")}"
if [[ $# == 0 ]]; then
mkdir -p "$UNIXNU_REPO/drivers/DarwinBoot"
ln -s "$HOME/UniXNU/package" "$UNIXNU_REPO/package"
cp -r "$w/chenfeng-handoff/DarwinBootPkg" "$UNIXNU_REPO/drivers/DarwinBoot/"
echo "$UNIXNU_REPO"
mkdir "$UNIXNU_REPO/mu"
tar -C "$HOME/mu-silicium" --exclude=.git --exclude=./Build --exclude=./.venv --exclude=./Conf/.cache -cf - . | tar -C "$UNIXNU_REPO/mu" -xf -
fi
cd "$UNIXNU_REPO/mu"
mkdir -p Build
cmp "$w/chenfeng-handoff/DarwinBootPkg/Driver/DarwinBoot.c" "$UNIXNU_REPO/drivers/DarwinBoot/DarwinBootPkg/Driver/DarwinBoot.c"
if [[ "$variant" == ios27-cpu ]]; then
  python3 - "$UNIXNU_REPO/drivers/DarwinBoot/DarwinBootPkg/Driver/DarwinBoot.c" "$w/ios27/Probe.inc" <<'PY'
import pathlib,sys
src,probe=map(pathlib.Path,sys.argv[1:])
s=src.read_text()
at='  Print (L"DARWINBOOT: command line:'
assert s.count(at)==1
src.write_text(s.replace(at, probe.read_text()+'\n'+at))
PY
fi
. "$HOME/mu-silicium/.venv/bin/activate"
touch "$UNIXNU_REPO/start"
python3 build_uefi.py -d chenfeng
test Mu-chenfeng.img -nt "$UNIXNU_REPO/start"
efi=Build/chenfengPkg/RELEASE_CLANGPDB/AARCH64/DarwinBoot.efi
grep -aFq 'chenfeng-ufs-map' "$efi"
cp "$efi" "$l/DarwinBoot.efi"
if [[ "$variant" == ios27-cpu ]]; then
  python3 -c 'import sys,pathlib; assert "IOS27 CPU CHECK".encode("utf-16le") in pathlib.Path(sys.argv[1]).read_bytes()' "$efi"
fi
cp Mu-chenfeng.img "$w/out/Mu-chenfeng-$variant.img"
sha256sum "$efi" "$w/out/Mu-chenfeng-$variant.img"
