#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/adopt-arg-patch.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
F="$HOME/chenfeng-local/drivers/NativeUfs/NativeUfs.cpp"
cp -f "$F" "$W/build-logs/NativeUfs.cpp.before-adoptarg"
python3 - "$F" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
if 'adoptArg' in t:
    print('already patched')
    raise SystemExit(0)
old = '''    unsigned adopt = 0;
    PE_parse_boot_argn ("native-ufs-adopt", &adopt, sizeof (adopt));
    if (adopt) {
      const uint64_t bus = (uint64_t (read32 (gHost.hc, 0x54)) << 32) | read32 (gHost.hc, 0x50);'''
new = '''    uint64_t adoptArg = 0;
    PE_parse_boot_argn ("native-ufs-adopt", &adoptArg, sizeof (adoptArg));
    if (adoptArg) {
      // Take the list address from the boot argument when it is a real address (decimal!), so this
      // path performs no controller read at all before the page is mapped.  "1" keeps the old
      // behaviour of reading UTRLBA, which is useful for a first look.
      const uint64_t bus = adoptArg > 1 ? adoptArg
                                        : ((uint64_t (read32 (gHost.hc, 0x54)) << 32) | read32 (gHost.hc, 0x50));'''
assert old in t, 'anchor'
p.write_text(t.replace(old, new, 1))
print('native-ufs-adopt now accepts the list address in decimal')
PY
grep -n 'adoptArg' "$F" | head -3
echo "ADOPT_ARG_PATCH_DONE"
