#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/uefi-diag-build.log"
mkdir -p "$(dirname "$LOG")" "$W/build-logs/run"
exec >"$LOG" 2>&1
F="$HOME/UniXNU/drivers/DarwinBoot/DarwinBootPkg/Driver/DarwinBoot.c"
cp -f "$F" "$W/build-logs/DarwinBoot.c.before-diag"

python3 - "$F" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
old = '''  Print (L"DARWINBOOT: boot refused: %r; firmware retained\\n", Status);
  return Status;'''
new = '''  Print (L"DARWINBOOT: boot refused: %r; firmware retained\\n", Status);
  //
  // chenfeng bring-up: keep the refusal reason on screen instead of flashing
  // past it on the way back to the bootloader menu.
  //
  CpuDeadLoop ();
  return Status;'''
assert old in t, 'Fail print not found'
p.write_text(t.replace(old, new, 1))
print('failure reason now stays on screen')
PY

echo "=== rebuild the loader ==="
cd "$HOME/mu-silicium" || exit 1
. .venv/bin/activate 2>/dev/null
python3 build_uefi.py -d chenfeng > "$W/build-logs/run/uefi-diag.log" 2>&1
echo "build rc=$?"
tail -3 "$W/build-logs/run/uefi-diag.log"
if [ -f Mu-chenfeng.img ]; then
  cp -f Mu-chenfeng.img "$W/out/Mu-chenfeng-diag.img"
  ls -l "$W/out/Mu-chenfeng-diag.img"
  sha256sum "$W/out/Mu-chenfeng-diag.img"
fi
echo "UEFI_DIAG_BUILD_DONE"
