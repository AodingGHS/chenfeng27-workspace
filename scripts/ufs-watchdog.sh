#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/ufs-watchdog.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
F="$HOME/chenfeng-local/drivers/NativeUfs/NativeUfs.cpp"
cp -f "$F" "$W/build-logs/NativeUfs.cpp.before-watchdog"
python3 - "$F" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()

# 1. every step is recorded, not just the one being traced
old = '''static void hostTrace (unsigned step, const char *name)
{
  unsigned trace = 0;'''
new = '''static volatile unsigned gLastStep = 0xffffffffU;
static void hostTrace (unsigned step, const char *name)
{
  gLastStep = step;
  unsigned trace = 0;'''
assert old in t, 'hostTrace'
t = t.replace(old, new, 1)

# 2. a watchdog thread that reports the last recorded step instead of hanging silently
old = '''void NativeUfs::adoptAndRead (unsigned level)
{'''
new = '''static void ufsWatchdog (void *, wait_result_t)
{
  IOSleep (15000);
  panic ("NATIVE_UFS watchdog: last step %u (0xffffffff = none recorded)", gLastStep);
}

static void startWatchdog (void)
{
  thread_t thread = nullptr;
  if (kernel_thread_start (ufsWatchdog, nullptr, &thread) == KERN_SUCCESS) {
    thread_deallocate (thread);
  }
}

void NativeUfs::adoptAndRead (unsigned level)
{
  startWatchdog ();'''
assert old in t, 'adoptAndRead'
t = t.replace(old, new, 1)

# 3. and for the bring-up probes too
old = '''  if (probe == 10) {
    // Read-only check before anything is flashed: LUN 0 GPT -> "userdata" -> its first block.
    const char *why = "";'''
new = '''  if (probe == 10) {
    startWatchdog ();
    // Read-only check before anything is flashed: LUN 0 GPT -> "userdata" -> its first block.
    const char *why = "";'''
assert old in t, 'probe 10'
t = t.replace(old, new, 1)
p.write_text(t)
print('watchdog added: reports gLastStep after 15 s')
PY
grep -n 'gLastStep\|ufsWatchdog\|startWatchdog' "$F" | head -10
echo "UFS_WATCHDOG_DONE"
