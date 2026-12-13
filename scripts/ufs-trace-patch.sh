#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/ufs-trace-patch.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
D="$HOME/chenfeng-local/drivers/NativeUfs"
cp -f "$D/NativeUfs.cpp" "$W/build-logs/NativeUfs.cpp.before-trace"
python3 - "$D/NativeUfs.cpp" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()

# 1. a trace helper driven by native-ufs-trace=N
anchor = 'static bool hostBringUp (const char **why)\n{'
assert anchor in t
helper = '''static void hostTrace (unsigned step, const char *name)
{
  unsigned trace = 0;
  if (PE_parse_boot_argn ("native-ufs-trace", &trace, sizeof (trace)) && trace == step) {
    panic ("NATIVE_UFS trace %u: %s", step, name);
  }
}

'''
t = t.replace(anchor, helper + anchor, 1)

# 2. trace points inside hostBringUp
pairs = [
    ('  gRootDiagnostic.stage = "SMMU and request list";\n  if (!hostStopQueue (why)) return false;',
     '  gRootDiagnostic.stage = "SMMU and request list";\n  hostTrace (2, "before hostStopQueue");\n  if (!hostStopQueue (why)) return false;\n  hostTrace (3, "after hostStopQueue");'),
    ('  smmuBypassStream (0x60, gHost.smmuMap, report, gHost.phys, gHost.dmaBytes);',
     '  hostTrace (4, "before smmuBypassStream");\n  smmuBypassStream (0x60, gHost.smmuMap, report, gHost.phys, gHost.dmaBytes);\n  hostTrace (5, "after smmuBypassStream");'),
]
for old, new in pairs:
    assert old in t, old[:60]
    t = t.replace(old, new, 1)
p.write_text(t)
print('trace points added: 2(before stop queue), 3(after), 4(before smmu), 5(after)')
PY
echo "=== trace calls ==="
grep -n 'hostTrace (' "$D/NativeUfs.cpp" | head -8
echo "UFS_TRACE_PATCH_DONE"
