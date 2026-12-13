#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/ufs-adopt-break.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
F="$HOME/chenfeng-local/drivers/NativeUfs/NativeUfs.cpp"
cp -f "$F" "$W/build-logs/NativeUfs.cpp.before-adoptbreak"
python3 - "$F" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()

# stop right before the first command of the adopt path, with the whole state
old = '''  if (level == 3) {
    panic ("NATIVE_UFS adopt: list replaced\\n"'''
new = '''  unsigned adoptBreak = 0;
  PE_parse_boot_argn ("native-ufs-adopt-break", &adoptBreak, sizeof (adoptBreak));
  if (adoptBreak == 1) {
    panic ("NATIVE_UFS adopt ready: phys=%llx hcs=%08x is=%08x db=%08x hce=%08x ba=%08x bau=%08x level=%u",
           phys, read32 (hc, 0x30), read32 (hc, 0x20), read32 (hc, 0x58), read32 (hc, 0x34),
           read32 (hc, 0x50), read32 (hc, 0x54), level);
  }
  if (level == 3) {
    panic ("NATIVE_UFS adopt: list replaced\\n"'''
assert old in t, 'adopt level 3'
t = t.replace(old, new, 1)
p.write_text(t)
print('adopt-break=1 added right before the first command')
PY
grep -n 'adopt ready\|adopt-break' "$F" | head -4
echo "UFS_ADOPT_BREAK_DONE"
