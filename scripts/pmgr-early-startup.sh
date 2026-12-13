#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/pmgr-early-startup.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

F="$HOME/UniXNU/out/chenfeng/tree/.cache/xnu-work/bsd/kern/bsd_init.c"
python3 - "$F" <<'PYEOF'
import sys
p = sys.argv[1]
s = open(p, encoding="utf-8").read()
if "CHENFENG_PMGR_EARLY" in s:
    print("already patched")
    raise SystemExit(0)

anchor = "#include <kern/startup.h>"
block = anchor + """

#if defined(XNU_SHENG_PMGR) && XNU_SHENG_PMGR
extern void sheng_pmgr_run(void);
static boolean_t sheng_pmgr_ran = FALSE;

/* CHENFENG_PMGR_EARLY: the original AMFI kext starts before bsd_init and will
 * not register its interface while the PMGR bridge is missing, so run the
 * bridge as an EARLY_BOOT startup instead of waiting for bsd_init. */
static void
sheng_pmgr_run_once(void)
{
	if (!sheng_pmgr_ran) {
		sheng_pmgr_ran = TRUE;
		sheng_pmgr_run();
	}
}
STARTUP(EARLY_BOOT, STARTUP_RANK_FIRST, sheng_pmgr_run_once);
#endif"""
if anchor not in s:
    raise SystemExit("startup.h include not found")
s = s.replace(anchor, block, 1)

old_call = """#if defined(XNU_SHENG_PMGR) && XNU_SHENG_PMGR
	extern void sheng_pmgr_run(void);
	boot_progress_stage("original PMGR nub start");
	sheng_pmgr_run();
	boot_progress_stage("original PMGR nub returned");
#endif"""
new_call = """#if defined(XNU_SHENG_PMGR) && XNU_SHENG_PMGR
	boot_progress_stage("original PMGR nub start");
	sheng_pmgr_run_once();
	boot_progress_stage("original PMGR nub returned");
#endif"""
if old_call not in s:
    raise SystemExit("bsd_init call site not found")
s = s.replace(old_call, new_call, 1)
open(p, "w", encoding="utf-8", newline="\n").write(s)
print("bsd_init.c patched: PMGR bridge runs as EARLY_BOOT startup")
PYEOF
grep -n -A6 "CHENFENG_PMGR_EARLY" "$F" | head -12

export PATH="/opt/unixnu-linux/bin:$PATH"
export UNIXNU_TOOLCHAIN=/opt/unixnu-linux
export UNIXNU_UEFI="$HOME/mu-silicium"
GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"
export CHENFENG_PMGR_FULL=1
DEV="$HOME/UniXNU-chenfeng"
cd "$HOME/UniXNU" || exit 1
echo "=== kernel $(date) ==="
./unixnu build kernel -D "$DEV" --local-drivers "$HOME/chenfeng-local/drivers" -j 16 > /tmp/pmgr-early.log 2>&1
echo "kernel rc=$?"
grep -n "error:" /tmp/pmgr-early.log | head -5
tail -2 /tmp/pmgr-early.log
echo "PMGR_EARLY_STARTUP_DONE $(date)"
