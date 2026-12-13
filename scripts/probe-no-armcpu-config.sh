#!/usr/bin/env bash
# CONFIG_XNU_ARMCPU=y still tells the kernel build to link build/armcpu/libArmCpu.a,
# which no longer exists now that the component is not selected.
set -eu
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/probe-no-armcpu-config.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
GW=$(ip route | awk '/^default/ {print $3; exit}')
export HTTP_PROXY="http://$GW:7890" HTTPS_PROXY="http://$GW:7890"
export http_proxy="$HTTP_PROXY" https_proxy="$HTTPS_PROXY"
export GIT_TERMINAL_PROMPT=0
cd "$W/device-repos/UniXNU-chenfeng27-probe" || exit 1
python3 - <<'PY'
import pathlib
p = pathlib.Path('configs/chenfeng27_defconfig')
t = p.read_text()
if 'CONFIG_XNU_ARMCPU' not in t:
    print('no ARMCPU line'); raise SystemExit(0)
t = t.replace('CONFIG_XNU_ARMCPU=y\n', '# CONFIG_XNU_ARMCPU is not set  (the ArmCpu component is not selected in this probe)\n')
p.write_text(t)
print('CONFIG_XNU_ARMCPU disabled')
PY
cat configs/chenfeng27_defconfig
git add configs/chenfeng27_defconfig
git commit -q -m "probe: disable CONFIG_XNU_ARMCPU with the component it builds"
git push origin HEAD:main 2>&1 | tail -2
echo "probe main: $(git ls-remote origin refs/heads/main | cut -f1)"
echo "PROBE_NO_ARMCPU_CONFIG_DONE"
