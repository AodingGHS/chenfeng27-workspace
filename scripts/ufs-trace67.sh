#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/ufs-trace67.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
F="$HOME/chenfeng-local/drivers/NativeUfs/NativeUfs.cpp"
cp -f "$F" "$W/build-logs/NativeUfs.cpp.before-trace67"
python3 - "$F" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()

# 1. the wait bound must fire in the sleeping path too: 2000 calls is a couple of seconds
old = '  if (++gWaitCalls > 20000000ULL) {'
new = '  if (++gWaitCalls > 2000ULL) {'
assert old in t
t = t.replace(old, new, 1)

# 2. traces around the power query and the wake
old = '''  uint32_t power = 0;
  gRootDiagnostic.stage = "power mode query";
  if (hostQueryRead (0x03, 0x02, &power) != kIOReturnSuccess) {'''
new = '''  uint32_t power = 0;
  gRootDiagnostic.stage = "power mode query";
  hostTrace (6, "before power mode query");
  if (hostQueryRead (0x03, 0x02, &power) != kIOReturnSuccess) {'''
assert old in t
t = t.replace(old, new, 1)

old = '''  gRootDiagnostic.power = power;
  if ((power & 0xff) != 0x11) {'''
new = '''  hostTrace (7, "after power mode query");
  gRootDiagnostic.power = power;
  if ((power & 0xff) != 0x11) {'''
assert old in t
t = t.replace(old, new, 1)
p.write_text(t)
print('trace 6/7 added, wait bound -> 2000')
PY
grep -n 'hostTrace (6\|hostTrace (7\|> 2000ULL' "$F" | head -5
echo "UFS_TRACE67_DONE"
