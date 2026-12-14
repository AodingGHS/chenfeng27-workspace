#!/bin/bash
set -e
export LANG=C.UTF-8
O=$(cd "$(dirname "$0")" && pwd)
W=$(cd "$O/../.." && pwd)
S=$HOME/chenfeng-local/p06c.work
B=$HOME/chenfeng-local/p06a1.work
L=package/UniXNUPkg/Library/UniXNULib
if [ ! -d "$S" ]; then
  mkdir "$S"
  tar -C "$B" --exclude=mu/Build --exclude=mu/Conf/.cache --exclude=.git --exclude=__pycache__ --exclude='*.img' -cf - mu package drivers | tar -C "$S" -xf -
fi
python3 "$O/patch.py" "$B/$L" "$S/$L"
diff -ruN "$B/$L" "$S/$L" >"$O/source.diff" || test $? = 1
cd "$S/mu"
mkdir -p Build
export UNIXNU_REPO="$S"
. "$HOME/mu-silicium/.venv/bin/activate"
python3 build_uefi.py -d chenfeng >"$O/build.log" 2>&1
IMG="$W/out/Mu-chenfeng-p06c-volumes.img"
cp -n Mu-chenfeng.img "$IMG"
cmp Mu-chenfeng.img "$IMG"
sha256sum "$IMG"
