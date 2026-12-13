#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/timer-pollcap-patch.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
F="$HOME/chenfeng-local/drivers/NativeUfs/NativeUfs.cpp"
T="$HOME/chenfeng-local/drivers/NativeUfs/TransferPoll.h"
cp -f "$F" "$W/build-logs/NativeUfs.cpp.before-timer"
cp -f "$T" "$W/build-logs/TransferPoll.h.before-timer"

python3 - "$T" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
if 'gPollLimit' in t:
    print('already patched (TransferPoll.h)')
    raise SystemExit(0)
old = '''template <class Port>
static UfsTransferEnd pollUfsTransfer(Port &port, UfsTransferPoll &state)
{
  for (;;) {
    ++state.polls;'''
new = '''// native-ufs-pollcap: a hard iteration bound.  The deadline below depends on mach_absolute_time();
// if the platform timer does not advance (it does not reliably with cpus=1 on this board) the loop
// would never end, so a counter is the only dependable bound.
static unsigned gPollLimit = 0;

template <class Port>
static UfsTransferEnd pollUfsTransfer(Port &port, UfsTransferPoll &state)
{
  for (;;) {
    ++state.polls;
    if (gPollLimit && state.polls > gPollLimit) return UfsTransferEnd::Timeout;'''
assert old in t, 'anchor'
p.write_text(t.replace(old, new, 1))
print('TransferPoll.h: gPollLimit bound added')
PY

python3 - "$F" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
if 'native-ufs-pollcap' in t:
    print('already patched (NativeUfs.cpp)')
    raise SystemExit(0)
anchor = '  PE_parse_boot_argn ("native-ufs-panic", &gPanicOnFail, sizeof (gPanicOnFail));'
assert anchor in t
t = t.replace(anchor, anchor + '\n  PE_parse_boot_argn ("native-ufs-pollcap", &gPollLimit, sizeof (gPollLimit));', 1)

# timer probe: measure whether mach_absolute_time advances across an IODelay
anchor2 = '''  PE_parse_boot_argn ("native-ufs-report", &report, sizeof (report));'''
assert anchor2 in t
block = '''  {
    unsigned timer = 0;
    PE_parse_boot_argn ("native-ufs-timer", &timer, sizeof (timer));
    if (timer) {
      const uint64_t t0 = mach_absolute_time ();
      IODelay (10000);
      const uint64_t t1 = mach_absolute_time ();
      IODelay (10000);
      const uint64_t t2 = mach_absolute_time ();
      uint64_t ns = 0;
      absolutetime_to_nanoseconds (t1 - t0, &ns);
      panic ("NATIVE_UFS timer: d1=%llu d2=%llu (first 10ms in ns=%llu)\\n"
             "t0=%llu t1=%llu t2=%llu",
             t1 - t0, t2 - t1, ns, t0, t1, t2);
    }
  }
'''
t = t.replace(anchor2, block + anchor2, 1)
p.write_text(t)
print('NativeUfs.cpp: native-ufs-pollcap + native-ufs-timer')
PY
grep -n 'gPollLimit\|native-ufs-timer' "$T" "$F" | head -6
echo "TIMER_POLLCAP_DONE"
