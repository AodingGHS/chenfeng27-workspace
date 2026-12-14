#!/bin/bash
set -eu
cd "$(dirname "$0")"
S=$HOME/chenfeng-local/p06c.work
L="$S/package/UniXNUPkg/Library/UniXNULib"
M="$S/mu/Mu_Basecore/MdePkg/Include"
python3 - "$L" <<'PY'
from pathlib import Path
import sys
l=Path(sys.argv[1])
v=(l/'Volume.c').read_text()
c=(l/'Config.c').read_text()
Path('read.inc').write_text(v[v.index('STATIC\nEFI_STATUS\nOpenRoot'):v.index('\n}',v.index('\nUniXNUReadFile ('))+2])
Path('try.inc').write_text(c[c.index('STATIC\nBOOLEAN\nTryVolume'):c.index('\nVOID\nUniXNUConfigLoad')])
PY
gcc -O1 -g -fshort-wchar -DMDEPKG_NDEBUG -I"$M" -I"$M/X64" -Ifmtinc -I"$L" -fsanitize=undefined,bounds -fno-sanitize-recover=all vol-test.c "$L/DiagFormat.c" -o vol-test
timeout 15 ./vol-test > vol-test.log
cat vol-test.log
