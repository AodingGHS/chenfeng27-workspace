#!/bin/bash
set -eu
cd "$(dirname "$0")"
O=$PWD
W=$(cd ../.. && pwd)
S=$HOME/chenfeng-local/p08.work
M=$S/mu/Mu_Basecore/MdePkg/Include
L=$S/package/UniXNUPkg/Library/UniXNULib
A=$S/mu/Build/chenfengPkg/RELEASE_CLANGPDB/AARCH64
python3 - "$L/Menu.c" <<'PY'
from pathlib import Path
import sys
t=Path(sys.argv[1]).read_text()
i=t.index('UINTN\nUniXNUMenuRun (')
Path('menu.inc').write_text(t[i:t.index('\n}',i)+2])
PY
gcc -DMDEPKG_NDEBUG -fshort-wchar -I"$M" -I"$M/X64" -fsanitize=undefined,bounds -fno-sanitize-recover=all menu.c -o menu-test
timeout 10 ./menu-test > menu.log
cat menu.log
for f in page_host_test.c page-host-test.sh formatter-test.sh; do
 sed 's/p0-6a1/p0-8/g;s/p06a1.work/p08.work/g;s/60602/60801/g' "../p0-6a1/$f" >"$f"
done
bash page-host-test.sh
bash formatter-test.sh
for f in page-host-test.log formatter-test.log; do tail -4 "$f"; grep -qx 'test rc=0' "$f"; done
mkdir -p extracted
python3 - "$S/mu/Mu-chenfeng.img" extracted <<'PY'
from pathlib import Path
t=Path('../p0-6c/extract-fat.py').read_text()
for name,g in [('UniXNU','9B665204-A133-47A2-9396-9E2B370A4E25'),('UniXNURamDiskDxe','75CA63AD-FBAE-4A06-92A0-F937C671251D'),('DarwinBoot','1B64AF87-8415-4B57-9B16-680D70913B9F'),('ButtonsDxe','5BD181DB-0487-4F1A-AE73-820E165611B3')]:
 ns={}
 exec(t.replace('961578FE-B6B7-44c3-AF35-6BC705CD2B1F',g).replace('Fat.efi',name+'.efi'),ns)
 assert name+'.efi' in ns['mods']
for name,labels in [('UniXNU',['60801 MENU','KEY %u','07 CALL LOADER']),('DarwinBoot',['P8 08 DARWINBOOT','P8 10 READ KERNEL','P8 15 BEFORE MAP'])]:
 for label in labels: assert label.encode('utf-16-le') in Path('extracted/'+name+'.efi').read_bytes(),label
PY
for f in UniXNU UniXNURamDiskDxe DarwinBoot; do cmp "extracted/$f.efi" "$A/$f.efi"; done
cmp extracted/UniXNURamDiskDxe.efi ../p0-6c/extracted/UniXNURamDiskDxe.efi
cmp extracted/ButtonsDxe.efi "$S/mu/Binaries/peridot/QcomPkg/Drivers/ButtonsDxe/ButtonsDxe.patched.efi"
IMG=../../out/Mu-chenfeng-p08-keys.img
if [ ! -e "$IMG" ]; then cp "$S/mu/Mu-chenfeng.img" "$IMG"; fi
cmp "$IMG" "$S/mu/Mu-chenfeng.img"
sha256sum "$IMG" ../../out/Mu-chenfeng-p06c-volumes.img ../../out/vendor_boot-chenfeng-p07-fat96.img extracted/*.efi source.diff > SHA256SUMS
sha256sum -c SHA256SUMS
