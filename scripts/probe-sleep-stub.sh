#!/usr/bin/env bash
# Provide arm64_platform_sleep_hook from a small stub archive instead of the sheng XNU patch,
# which does not apply to the arm64e tree.
set -eu
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/probe-sleep-stub.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
GW=$(ip route | awk '/^default/ {print $3; exit}')
export HTTP_PROXY="http://$GW:7890" HTTPS_PROXY="http://$GW:7890"
export http_proxy="$HTTP_PROXY" https_proxy="$HTTPS_PROXY"
export GIT_TERMINAL_PROMPT=0
REPO="$W/device-repos/UniXNU-chenfeng27-probe"
cd "$REPO"

# 1) the borrowed patch does not apply: drop it from the series and from the tree.
rm -f patches/xnu/sheng-platform-sleep.patch
cat > patches/xnu/series <<'SERIES'
# Device-specific XNU patches, applied after the arch, SoC and OS series.
# Empty: this diagnostic stand-in needs no source change. arm64_platform_sleep_hook,
# which the reused SM8550 ArmCpu driver needs, is provided by a stub archive instead
# (scripts/build-platform-sleep-stub.py) because the sheng patch for it does not apply
# to the arm64e tree.
SERIES

# 2) build the stub archive with the kernel toolchain.
cat > scripts/build-platform-sleep-stub.py <<'PY'
#!/usr/bin/env python3
"""Provide arm64_platform_sleep_hook for a kernel-only diagnostic build.

The reused SM8550 ArmCpu driver assigns into this pointer, so the symbol must exist at link
time. On the sheng board the definition comes from a device XNU patch that does not apply to
this arm64e tree, so this recipe compiles the definition on its own. A real SM8635 port must
replace it with its own platform sleep glue.
"""
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / 'build/platform-sleep-stub'
OUT.mkdir(parents=True, exist_ok=True)

source = OUT / 'PlatformSleepStub.c'
source.write_text(
    '// Diagnostic stand-in for the board platform sleep hook.\n'
    'typedef int boolean_t;\n'
    'void (*arm64_platform_sleep_hook)(boolean_t) = 0;\n')
subprocess.check_call(['xcrun', '--sdk', 'iphoneos', 'clang', '-arch', 'arm64e', '-mkernel',
                       '-miphoneos-version-min=27.0', '-Os', '-c', str(source),
                       '-o', str(OUT / 'PlatformSleepStub.o')], timeout=120)
archive = OUT / 'libPlatformSleepStub.a'
archive.unlink(missing_ok=True)
subprocess.check_call(['xcrun', 'ar', 'rcs', str(archive), str(OUT / 'PlatformSleepStub.o')],
                      timeout=120)
print(f'platform sleep stub: {archive}')
PY
chmod +x scripts/build-platform-sleep-stub.py

# 3) run it from [kernel] archives and force-load its archive at link time.
python3 - <<'PY'
import pathlib
p = pathlib.Path('/mnt/e/新建文件夹 (2)/device-repos/UniXNU-chenfeng27-probe/board.toml')
t = p.read_text()
if 'build-platform-sleep-stub.py' not in t:
    t = t.replace('  "build-libpthread-kernel.py",\n',
                  '  "build-libpthread-kernel.py",\n  "build-platform-sleep-stub.py",\n', 1)
    p.write_text(t)
    print('archives updated')
q = pathlib.Path('/mnt/e/新建文件夹 (2)/device-repos/UniXNU-chenfeng27-probe/configs/chenfeng27_defconfig')
c = q.read_text()
if 'CONFIG_XNU_EXTRA_LD_ARCHIVES' not in c:
    c += ('# arm64_platform_sleep_hook, which the reused SM8550 ArmCpu driver needs.\n'
          'CONFIG_XNU_EXTRA_LD_ARCHIVES="-Wl,-force_load,{tree}/build/platform-sleep-stub/libPlatformSleepStub.a"\n')
    q.write_text(c)
    print('defconfig updated')
PY

python3 -m py_compile scripts/build-platform-sleep-stub.py && echo "script compiles"
grep -n 'sleep' board.toml configs/chenfeng27_defconfig

git add -A
git commit -q -m "probe: provide arm64_platform_sleep_hook from a stub archive (sheng patch does not apply)"
git push origin HEAD:main 2>&1 | tail -3
echo "probe main: $(git ls-remote origin refs/heads/main | cut -f1)"
echo "PROBE_SLEEP_STUB_DONE"
