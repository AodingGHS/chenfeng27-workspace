#!/usr/bin/env bash
# Recreate the 60801 source tree without touching the input checkouts.
set -euo pipefail
D=$(cd "$(dirname "$0")" && pwd)
W=$(cd "$D/../.." && pwd)
U=$HOME/UniXNU
M=$HOME/mu-silicium/Mu_Basecore/MdePkg
T=$(mktemp -d)
echo "Working directory $T"
mkdir -p "$T/drivers/DarwinBoot"
git -C "$U" archive 0ae5817064e64896e2bdb1b73ec5bbce6d7d68ff package | tar -C "$T" -xf -
cp -r "$W/chenfeng-handoff/DarwinBootPkg" "$T/drivers/DarwinBoot/"
cd "$T"
git apply --check "$D/60801.patch"
git apply "$D/60801.patch"
sha256sum -c "$D/60801.sha256"
L="$T/package/UniXNUPkg/Library/UniXNULib"
python3 - "$L" <<'PY'
from pathlib import Path
import sys
l=Path(sys.argv[1])
v=(l/'Volume.c').read_text()
c=(l/'Config.c').read_text()
t=(l/'Menu.c').read_text()
u=(l/'Ui.c').read_text()
i=t.index('UINTN\nUniXNUMenuRun (')
Path('menu.inc').write_text(t[i:t.index('\n}',i)+2])
Path('page_under_test.inc').write_text(u[u.index('#define UNIXNU_DIAG_FORCED_MS'):])
Path('read.inc').write_text(v[v.index('STATIC\nEFI_STATUS\nOpenRoot'):v.index('\n}',v.index('\nUniXNUReadFile ('))+2])
Path('try.inc').write_text(c[c.index('STATIC\nBOOLEAN\nTryVolume'):c.index('\nVOID\nUniXNUConfigLoad')])
PY
compile_host() {
  gcc -O1 -DMDEPKG_NDEBUG -fshort-wchar -I"$M/Include" -I"$M/Include/X64" \
    -I. -I"$L" -I"$T/package/UniXNUPkg/Include" "$@"
}
compile_host "$D/host_replay.c" "$M/Library/BaseUefiDecompressLib/BaseUefiDecompressLib.c" -o host_replay
compile_host "$D/menu.c" -fsanitize=undefined,bounds -fno-sanitize-recover=all -o menu
compile_host "$D/vol-test.c" "$L/DiagFormat.c" -fsanitize=undefined,bounds -fno-sanitize-recover=all -o vol-test
compile_host "$D/page_host_test.c" -o page-test
compile_host "$D/test_format2.c" "$L/DiagFormat.c" -o fmt-test
for name in menu vol-test page-test fmt-test; do timeout 120 "./$name"; done
echo "PASS $T"
