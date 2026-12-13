#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/ufs-fix-flag.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
F="$HOME/chenfeng-local/drivers/NativeUfs/NativeUfs.cpp"
cp -f "$F" "$W/build-logs/NativeUfs.cpp.before-fixflag"
python3 - "$F" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
if 'gUfsFix' in t:
    print('already patched')
    raise SystemExit(0)

# global switch, parsed with the other board switches
old = '''  PE_parse_boot_argn ("native-ufs-nostop", &gNoStop, sizeof (gNoStop));'''
new = '''  PE_parse_boot_argn ("native-ufs-nostop", &gNoStop, sizeof (gNoStop));
  PE_parse_boot_argn ("native-ufs-fix", &gUfsFix, sizeof (gUfsFix));'''
assert old in t
t = t.replace(old, new, 1)

# declare the global next to gDmaBias
old = 'static uint64_t gDmaBias = 0;   // kernel physical = device address + DRAM base on this board'
new = old + '\nstatic unsigned gUfsFix = 0;      // native-ufs-fix: apply every bring-up fix that needs a boot arg'
assert old in t
t = t.replace(old, new, 1)

# hibernate block honours the combined switch
old = '''    PE_parse_boot_argn ("native-ufs-hibexit", &hibexit, sizeof (hibexit));
    if (hibexit) {'''
new = '''    PE_parse_boot_argn ("native-ufs-hibexit", &hibexit, sizeof (hibexit));
    if (gUfsFix && !hibexit) hibexit = 1;              // native-ufs-fix implies the hibernate exit
    if (hibexit) {'''
assert old in t
t = t.replace(old, new, 1)

# task-management block honours the combined switch
old = '''    PE_parse_boot_argn ("native-ufs-tm", &tm, sizeof (tm));
    if (tm) {'''
new = '''    PE_parse_boot_argn ("native-ufs-tm", &tm, sizeof (tm));
    if (gUfsFix && !tm) tm = 1;                        // native-ufs-fix implies the TM list
    if (tm) {'''
assert old in t
t = t.replace(old, new, 1)
p.write_text(t)
print('native-ufs-fix=1 added (hibernate exit + task-management list)')
PY
grep -n 'gUfsFix' "$F" | head -6
echo "UFS_FIX_FLAG_DONE"
