#!/bin/bash
set -eu
export LANG=C.UTF-8
O=$(cd "$(dirname "$0")" && pwd)
W=$(cd "$O/../.." && pwd)
S=$HOME/chenfeng-local/p08.work
B=$HOME/chenfeng-local/p06c.work
L=package/UniXNUPkg/Library/UniXNULib
D=drivers/DarwinBoot/DarwinBootPkg/Driver
if [ ! -d "$S" ]; then
  mkdir "$S"
  tar -C "$B" --exclude=mu/Build --exclude=mu/Conf/.cache --exclude=.git --exclude=__pycache__ --exclude='*.img' -cf - mu package drivers | tar -C "$S" -xf -
fi
python3 "$O/patch.py" "$B" "$S"
for f in "$L" "$D"; do diff -ruN "$B/$f" "$S/$f" || test $? = 1; done >"$O/source.diff"
cd "$S/mu"
mkdir -p Build
export UNIXNU_REPO="$S"
. "$HOME/mu-silicium/.venv/bin/activate"
python3 build_uefi.py -d chenfeng >"$O/build.log" 2>&1
sha256sum Mu-chenfeng.img
