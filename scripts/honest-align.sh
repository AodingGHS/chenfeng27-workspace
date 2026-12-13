#!/usr/bin/env bash
# Keep the honest target repository aligned with what the probe taught us, so a real SM8635 feed
# only has to supply the SoC sources.
set -eu
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/honest-align.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
GW=$(ip route | awk '/^default/ {print $3; exit}')
export HTTP_PROXY="http://$GW:7890" HTTPS_PROXY="http://$GW:7890"
export http_proxy="$HTTP_PROXY" https_proxy="$HTTPS_PROXY"
export GIT_TERMINAL_PROMPT=0
SRC="$W/device-repos/UniXNU-chenfeng27-probe"
DST="$W/device-repos/UniXNU-chenfeng27"
cd "$DST" || exit 1

echo "=== port the stack-shift patch and the supporting recipes ==="
cp -f "$SRC/patches/xnu/chenfeng-kernel-stack-shift.patch" patches/xnu/
cp -f "$SRC/patches/xnu/series" patches/xnu/series
cp -f "$SRC/scripts/build-platform-sleep-stub.py" scripts/
cp -f "$SRC/scripts/fileset-reference-logged.py" scripts/
chmod +x scripts/*.py

python3 - <<'PY'
import pathlib
b = pathlib.Path('board.toml')
t = b.read_text()
changed = False
if '  "build-platform-sleep-stub.py",' not in t:
    t = t.replace('  "build-libpthread-kernel.py",\n',
                  '  "build-libpthread-kernel.py",\n'
                  '  # Satisfies the reused ArmCpu driver\'s weak arm64_platform_sleep_hook reference; a\n'
                  '  # real SM8635 port must replace it with its own platform sleep glue.\n'
                  '  "build-platform-sleep-stub.py",\n', 1)
    changed = True
if 'fileset-reference-logged.py' not in t:
    t = t.replace('  "build-platform-sleep-stub.py",\n',
                  '  "build-platform-sleep-stub.py",\n'
                  '  # The prelink step reads a symbol-bearing RELEASE kernel.\n'
                  '  "fileset-reference-logged.py --tree .",\n', 1)
    changed = True
if changed:
    b.write_text(t)
    print('board.toml: archive steps added')
else:
    print('board.toml: already aligned')

c = pathlib.Path('configs/chenfeng27_defconfig')
d = c.read_text()
if 'CONFIG_XNU_ARMCPU' not in d:
    d = d.replace('CONFIG_XNU_ARM_DT_PLATFORM=y\n', 'CONFIG_XNU_ARM_DT_PLATFORM=y\nCONFIG_XNU_ARMCPU=y\n')
    c.write_text(d)
    print('defconfig: CONFIG_XNU_ARMCPU=y added')
PY

sed -n '1,40p' board.toml
git add -A
git commit -q -m "chenfeng27: carry the probe's stack-shift patch and prelink prerequisites"
git push origin HEAD:main 2>&1 | tail -2
echo "honest main: $(git ls-remote origin refs/heads/main | cut -f1)"
echo "HONEST_ALIGN_DONE"
