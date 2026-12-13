#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/pmgr-early-2.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

cd "$HOME/UniXNU/out/chenfeng/tree/.cache/xnu-work" || exit 1
echo "== revert the bsd_init edit that conflicts with the patch series =="
git checkout -- bsd/kern/bsd_init.c && echo "reverted"

F="osfmk/arm64/loose_ends.c"
python3 - "$F" <<'PYEOF'
import sys
p = sys.argv[1]
s = open(p, encoding="utf-8").read()
if "CHENFENG_PMGR_EARLY" in s:
    print("already patched")
    raise SystemExit(0)
s += """

#if defined(XNU_SHENG_PMGR) && XNU_SHENG_PMGR
#include <kern/startup.h>
extern void sheng_pmgr_run(void);
static boolean_t sheng_pmgr_ran = FALSE;

/* CHENFENG_PMGR_EARLY: the original AMFI kext starts before bsd_init and will
 * not register its interface while the PMGR bridge is missing, so the bridge
 * runs as an EARLY_BOOT startup. bsd_init calls this once-wrapper as well. */
void
sheng_pmgr_run_once(void)
{
	if (!sheng_pmgr_ran) {
		sheng_pmgr_ran = TRUE;
		sheng_pmgr_run();
	}
}
STARTUP(EARLY_BOOT, STARTUP_RANK_FIRST, sheng_pmgr_run_once);
#endif
"""
open(p, "w", encoding="utf-8", newline="\n").write(s)
print("loose_ends.c patched")
PYEOF
grep -n -A3 "CHENFENG_PMGR_EARLY" "$F" | head -6

python3 - <<'PYEOF'
import pathlib
p = pathlib.Path.home()/"UniXNU/out/chenfeng/tree/.cache/xnu-work/bsd/kern/bsd_init.c"
s = p.read_text(encoding="utf-8")
if "sheng_pmgr_run_once" not in s:
    s = s.replace("	sheng_pmgr_run();", "	sheng_pmgr_run_once();", 1)
    s = s.replace("#if defined(XNU_SHENG_PMGR) && XNU_SHENG_PMGR\n	extern void sheng_pmgr_run(void);",
                  "#if defined(XNU_SHENG_PMGR) && XNU_SHENG_PMGR\n	extern void sheng_pmgr_run_once(void);", 1)
    p.write_text(s, encoding="utf-8", newline="\n")
    print("bsd_init.c call switched to the once-wrapper")
else:
    print("bsd_init.c already uses the wrapper")
PYEOF

export PATH="/opt/unixnu-linux/bin:$PATH"
export UNIXNU_TOOLCHAIN=/opt/unixnu-linux
export UNIXNU_UEFI="$HOME/mu-silicium"
GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"
export CHENFENG_PMGR_FULL=1
cd "$HOME/UniXNU" || exit 1
echo "=== kernel $(date) ==="
./unixnu build kernel -D "$HOME/UniXNU-chenfeng" --local-drivers "$HOME/chenfeng-local/drivers" -j 16 > /tmp/pmgr-early2.log 2>&1
echo "kernel rc=$?"
grep -n "error:" /tmp/pmgr-early2.log | head -5
tail -3 /tmp/pmgr-early2.log
echo "PMGR_EARLY2_DONE $(date)"
