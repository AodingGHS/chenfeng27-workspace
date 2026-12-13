#!/usr/bin/env bash
set -euo pipefail
w="$(cd "$(dirname "$0")/.." && pwd)"
l="$w/build-logs/sm8635/mr1"
v=1
if [[ $# == 1 && "$1" =~ ^--mr([23])$ ]]; then
  v=${BASH_REMATCH[1]}
  l="$w/build-logs/sm8635/mr$v"
elif [[ $# != 0 ]]; then exit 2; fi
mkdir -p "$l" "$HOME/chenfeng-local"
exec >"$l/build.log" 2>&1
export UNIXNU_REPO="$(mktemp -d "$HOME/chenfeng-local/memreview.XXXXXXXX")"
echo "$UNIXNU_REPO"
mkdir -p "$UNIXNU_REPO/drivers/DarwinBoot" "$UNIXNU_REPO/mu"
if [[ $v != 1 ]]; then
  cp -r "$HOME/UniXNU/package" "$UNIXNU_REPO/package"
else
  ln -s "$HOME/UniXNU/package" "$UNIXNU_REPO/package"
fi
cp -r "$w/chenfeng-handoff/DarwinBootPkg" "$UNIXNU_REPO/drivers/DarwinBoot/"
d="$UNIXNU_REPO/drivers/DarwinBoot/DarwinBootPkg/Driver"
python3 -B "$w/ios27/stage_memory_review.py" "$d" "$@"
cp "$d/MemoryReviewRows.inc" "$l/"
if [[ $v != 1 ]]; then
  cp "$UNIXNU_REPO/package/UniXNUPkg/Library/UniXNULib/Mr2.inc" "$l/Mr$v.inc"
  g++ -std=c++17 -Wall -Wextra -Werror -fsanitize=undefined -fno-sanitize-recover=all -I"$l" "$w/ios27/test_memory_review.cpp" -o "$l/test-mr$v"
  "$l/test-mr$v" >"$l/tests.log"
fi
tar -C "$HOME/mu-silicium" --exclude=.git --exclude=./Build --exclude=./.venv --exclude=./Conf/.cache -cf - . | tar -C "$UNIXNU_REPO/mu" -xf -
cd "$UNIXNU_REPO/mu"
mkdir -p Build
cmp "$w/chenfeng-mu/Platforms/Xiaomi/chenfengPkg/Library/MemoryMapLib/MemoryMapLib.c" Platforms/Xiaomi/chenfengPkg/Library/MemoryMapLib/MemoryMapLib.c
. "$HOME/mu-silicium/.venv/bin/activate"
touch "$UNIXNU_REPO/start"
python3 build_uefi.py -d chenfeng
test Mu-chenfeng.img -nt "$UNIXNU_REPO/start"
if [[ $v != 1 ]]; then
  efi=Build/chenfengPkg/RELEASE_CLANGPDB/AARCH64/UniXNU.efi
  python3 -B "$w/ios27/verify_mr2.py" "$efi" Mu-chenfeng.img "$v"
  cp "$efi" "$l/UniXNU.efi"
  cp Mu-chenfeng.img "$w/out/Mu-chenfeng-memory-review$v.img"
  sha256sum "$efi" "$w/out/Mu-chenfeng-memory-review$v.img"
  exit 0
fi
efi=Build/chenfengPkg/RELEASE_CLANGPDB/AARCH64/DarwinBoot.efi
python3 - "$efi" <<'PY'
import sys,pathlib
b=pathlib.Path(sys.argv[1]).read_bytes()
assert b.startswith(b"MZ") and all(m.encode("utf-16le") in b for m in ["MR1 CHENFENG", "MR1 END", "OLD-XNU"])
assert "DARWINBOOT: command line:".encode("utf-16le") not in b
assert pathlib.Path("Mu-chenfeng.img").read_bytes().startswith(b"ANDROID!")
PY
cp "$efi" "$l/DarwinBoot.efi"
cp Mu-chenfeng.img "$w/out/Mu-chenfeng-memory-review.img"
sha256sum "$efi" "$w/out/Mu-chenfeng-memory-review.img"
