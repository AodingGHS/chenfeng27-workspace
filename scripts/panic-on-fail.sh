#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/panic-on-fail.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
F="$HOME/chenfeng-local/drivers/NativeUfs/NativeUfs.cpp"
cp -f "$F" "$W/build-logs/NativeUfs.cpp.before-panicfail"
python3 - "$F" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
if 'native-ufs-panic' in t:
    print('already patched')
    raise SystemExit(0)

old = 'static unsigned gNoIS = 0;'
if old not in t:
    old = None

# parse the switch next to the other board switches
anchor = '  PE_parse_boot_argn ("native-ufs-nois", &gNoIS, sizeof (gNoIS));'
assert anchor in t
t = t.replace(anchor, anchor + '\n  PE_parse_boot_argn ("native-ufs-panic", &gPanicOnFail, sizeof (gPanicOnFail));', 1)

# declare it next to gNoIS's definition (in RootCommands.h the port uses gNoIS; gPanicOnFail is only
# used in this file, so a file-scope static above hostBringUp is enough)
anchor2 = 'static uint64_t gDmaLimit = 0;'
assert anchor2 in t
t = t.replace(anchor2, 'static unsigned gPanicOnFail = 0;   // native-ufs-panic: turn a silent bring-up failure into a panic\n' + anchor2, 1)

# startRoot: panic instead of returning quietly
old = '''  if (!hostBringUp (&why)) {
    rootDiagnosticFailure (why);
    IOLog ("NativeUfs: root bring-up failed: %s\\n", why);
    return false;
  }'''
new = '''  if (!hostBringUp (&why)) {
    rootDiagnosticFailure (why);
    IOLog ("NativeUfs: root bring-up failed: %s\\n", why);
    if (gPanicOnFail) panic ("NATIVE_UFS bringup failed: %s", why);
    return false;
  }'''
assert old in t, 'bringup anchor'
t = t.replace(old, new, 1)

old = '''    rootDiagnosticFailure (layout ? why : "root layout allocation failed");
    IOLog ("NativeUfs: root layout failed: %s\\n", why);'''
new = '''    rootDiagnosticFailure (layout ? why : "root layout allocation failed");
    IOLog ("NativeUfs: root layout failed: %s\\n", why);
    if (gPanicOnFail) panic ("NATIVE_UFS root layout failed: %s", layout ? why : "allocation");'''
assert old in t, 'layout anchor'
t = t.replace(old, new, 1)

old = '''    rootDiagnosticFailure ("root manifest rejected");
    IOLog ("NativeUfs: no valid root manifest in userdata (status %u, magic %08x %08x)\\n",
           layout->manifestStatus, layout->magic0, layout->magic1);'''
new = '''    rootDiagnosticFailure ("root manifest rejected");
    IOLog ("NativeUfs: no valid root manifest in userdata (status %u, magic %08x %08x)\\n",
           layout->manifestStatus, layout->magic0, layout->magic1);
    if (gPanicOnFail) panic ("NATIVE_UFS root manifest rejected: status=%u magic=%08x %08x",
                             layout->manifestStatus, layout->magic0, layout->magic1);'''
assert old in t, 'manifest anchor'
t = t.replace(old, new, 1)
p.write_text(t)
print('native-ufs-panic=1 added (bring-up, layout and manifest failures panic)')
PY
grep -n 'native-ufs-panic\|gPanicOnFail' "$F" | head -6
echo "PANIC_ON_FAIL_DONE"
