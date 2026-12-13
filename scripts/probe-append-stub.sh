#!/usr/bin/env bash
# Keep ArmCpu selected (the arch profile wants it) and satisfy its weak reference by appending a
# one-symbol object to build/armcpu/libArmCpu.a, which both the kernel link and the RELEASE
# reference link already include.
set -eu
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/probe-append-stub.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
GW=$(ip route | awk '/^default/ {print $3; exit}')
export HTTP_PROXY="http://$GW:7890" HTTPS_PROXY="http://$GW:7890"
export http_proxy="$HTTP_PROXY" https_proxy="$HTTPS_PROXY"
export GIT_TERMINAL_PROMPT=0
REPO="$W/device-repos/UniXNU-chenfeng27-probe"
cd "$REPO" || exit 1

python3 - <<'PY'
import pathlib
b = pathlib.Path('board.toml')
t = b.read_text()
old_comp = ('# ArmCpu is intentionally absent: the RELEASE reference build links its own archive list and\n'
            '# does not carry CONFIG_XNU_EXTRA_LD_ARCHIVES, so its arm64_platform_sleep_hook reference cannot\n'
            '# be satisfied. This repository only needs a kernel that compiles, links and prelinks.\n'
            'include = ["ArmDTPlatform", "XnuPrelink"]')
new_comp = ('# ArmCpu stays selected, as the arch profile expects it. Its weak reference to\n'
            '# arm64_platform_sleep_hook is satisfied by appending a one-symbol object to its own archive\n'
            '# (scripts/build-platform-sleep-stub.py), which both links already include.\n'
            'include = ["ArmDTPlatform", "ArmCpu", "XnuPrelink"]')
if new_comp not in t:
    assert old_comp in t, 'component anchor'
    t = t.replace(old_comp, new_comp, 1)
if '  "component:ArmCpu",' not in t:
    t = t.replace('  "component:ArmDTPlatform",\n',
                  '  "component:ArmDTPlatform",\n  "component:ArmCpu",\n', 1)
if '  "build-platform-sleep-stub.py",' not in t:
    t = t.replace('  "build-libpthread-kernel.py",\n',
                  '  "build-libpthread-kernel.py",\n  "build-platform-sleep-stub.py",\n', 1)
b.write_text(t)
print('board.toml: ArmCpu restored, stub archive step re-added')

c = pathlib.Path('configs/chenfeng27_defconfig')
d = c.read_text()
d = d.replace('# CONFIG_XNU_ARMCPU is not set  (the ArmCpu component is not selected in this probe)\n',
              'CONFIG_XNU_ARMCPU=y\n')
c.write_text(d)
print('defconfig: CONFIG_XNU_ARMCPU=y')
PY

cat > scripts/build-platform-sleep-stub.py <<'PY'
#!/usr/bin/env python3
"""Define arm64_platform_sleep_hook inside the archive that references it.

The reused SM8550 ArmCpu driver assigns into this pointer, so the symbol has to exist at link
time. On the sheng board the definition comes from a device XNU patch that does not apply to
this arm64e tree. The RELEASE reference build links its own archive list and does not pick up
CONFIG_XNU_EXTRA_LD_ARCHIVES, but it does link build/armcpu/libArmCpu.a, so put the definition
there. A real SM8635 port must supply its own platform sleep glue instead.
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
object_file = OUT / 'PlatformSleepStub.o'
subprocess.check_call(['xcrun', '--sdk', 'iphoneos', 'clang', '-arch', 'arm64e', '-mkernel',
                       '-miphoneos-version-min=27.0', '-Os', '-c', str(source),
                       '-o', str(object_file)], timeout=120)

armcpu = ROOT / 'build/armcpu/libArmCpu.a'
if armcpu.is_file():
    subprocess.check_call(['xcrun', 'ar', 'rcs', str(armcpu), str(object_file)], timeout=120)
    print(f'appended the platform sleep stub to {armcpu}')
else:
    fallback = OUT / 'libPlatformSleepStub.a'
    fallback.unlink(missing_ok=True)
    subprocess.check_call(['xcrun', 'ar', 'rcs', str(fallback), str(object_file)], timeout=120)
    print(f'ArmCpu archive missing; built {fallback} instead')
PY
chmod +x scripts/build-platform-sleep-stub.py
python3 -m py_compile scripts/build-platform-sleep-stub.py && echo 'stub script compiles'

sed -n '12,40p' board.toml
git add -A
git commit -q -m "probe: satisfy arm64_platform_sleep_hook inside libArmCpu.a for both links"
git push origin HEAD:main 2>&1 | tail -2
echo "probe main: $(git ls-remote origin refs/heads/main | cut -f1)"
echo "PROBE_APPEND_STUB_DONE"
