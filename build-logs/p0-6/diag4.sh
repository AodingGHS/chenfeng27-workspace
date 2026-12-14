#!/usr/bin/env bash
set -eu
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
S=/home/sx/chenfeng-local/p04diag
cp -f "$S/mu/Mu-chenfeng.img" "$W/out/Mu-chenfeng-p04-diag4.img"
ls -l "$W/out/Mu-chenfeng-p04-diag4.img"
sha256sum "$W/out/Mu-chenfeng-p04-diag4.img"
echo
APP=$(find "$S/mu/Build/chenfengPkg" -name 'UniXNU.efi' | head -1)
echo "app: $APP"
python3 - "$APP" <<'PY'
import sys
d = open(sys.argv[1], 'rb').read()
for s in (b'FS DETAIL', b'RAMDISK FS', b'CHENFENG P0-4 DIAG', b'CONFIG OPEN', b'FILESYSTEM'):
    print(('found  ' if s in d else 'MISSING'), s.decode())
PY
echo "DIAG4_DONE"
