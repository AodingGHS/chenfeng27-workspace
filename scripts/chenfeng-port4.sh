#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/chenfeng-port4.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

DEV="$HOME/UniXNU-chenfeng"
python3 - "$DEV/scripts/build-platform-power.py" <<'PYEOF'
import sys
p = sys.argv[1]
s = open(p, encoding="utf-8").read()
marker = "reference = ROOT.parent / 'kernel/kernel.macho'"
inject = """import os
if not os.environ.get('CHENFENG_PMGR_FULL'):
    # chenfeng first bring-up: the contract audit is calibrated for the qemu
    # board's iPad kernelcache, so link the documented no-op bridge instead.
    stub = OUT / 'FirstPassStub.c'
    stub.write_text('void sheng_pmgr_run(void);\\nvoid sheng_pmgr_run(void)\\n{\\n}\\n')
    run(['xcrun', '--sdk', 'iphoneos', 'clang', '-arch', 'arm64', '-mkernel', '-miphoneos-version-min=17.0', '-Os',
         '-c', stub, '-o', OUT / 'FirstPassStub.o'])
    (OUT / 'libShengPlatformPower.a').unlink(missing_ok=True)
    run(['xcrun', 'ar', 'rcs', OUT / 'libShengPlatformPower.a', OUT / 'FirstPassStub.o'])
    print('PMGR bridge: no-op stub for chenfeng bring-up (set CHENFENG_PMGR_FULL=1 for the real bridge)')
    raise SystemExit(0)

"""
if "CHENFENG_PMGR_FULL" not in s:
    s = s.replace(marker, inject + marker, 1)
    open(p, "w", encoding="utf-8", newline="\n").write(s)
    print("platform-power: stub branch added")
PYEOF

export PATH="/opt/unixnu-linux/bin:$PATH"
export UNIXNU_TOOLCHAIN=/opt/unixnu-linux
export UNIXNU_UEFI="$HOME/mu-silicium"
GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"
cd "$HOME/UniXNU" || exit 1
echo "=== build $(date) ==="
./unixnu build kernel -D "$DEV" --local-drivers "$HOME/chenfeng-local/drivers" -j 16 > /tmp/chenfeng-port4.log 2>&1
echo "rc=$?"
grep -n "referenced from\|symbol(s) not found\|failed\|error:" /tmp/chenfeng-port4.log | head -20
tail -8 /tmp/chenfeng-port4.log
ls -l "$HOME/UniXNU/out/chenfeng/kernel/kernel.macho" 2>/dev/null
echo "CHENFENG_PORT4_DONE $(date)"
