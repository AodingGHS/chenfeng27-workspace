#!/usr/bin/env bash
# The RELEASE reference build links its own archive list and does not pick up CONFIG_XNU_EXTRA_LD_ARCHIVES,
# so the sleep-hook stub never reaches it. Drop the optional ArmCpu component instead: this repository
# only needs a kernel that compiles, links and prelinks.
set -eu
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/probe-drop-armcpu.log"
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
old = ('# The device include replaces the arch list: keep XnuPrelink, or kits/XnuPrelink is missing\n'
       '# from the assembled tree and the prelink step cannot run.\n'
       'include = ["ArmDTPlatform", "ArmCpu", "XnuPrelink"]')
new = ('# The device include replaces the arch list: keep XnuPrelink, or kits/XnuPrelink is missing\n'
       '# from the assembled tree and the prelink step cannot run.\n'
       '# ArmCpu is intentionally absent: the RELEASE reference build links its own archive list and\n'
       '# does not carry CONFIG_XNU_EXTRA_LD_ARCHIVES, so its arm64_platform_sleep_hook reference cannot\n'
       '# be satisfied. This repository only needs a kernel that compiles, links and prelinks.\n'
       'include = ["ArmDTPlatform", "XnuPrelink"]')
if new in t:
    print('already without ArmCpu'); raise SystemExit(0)
assert old in t, 'component anchor missing'
t = t.replace(old, new, 1)
# The stub archive is no longer referenced; drop its archive entry but keep the file for reference.
t = t.replace('  "build-platform-sleep-stub.py",\n', '')
b.write_text(t)
print('ArmCpu and the stub archive entry removed')

c = pathlib.Path('configs/chenfeng27_defconfig')
d = c.read_text()
line = 'CONFIG_XNU_EXTRA_LD_ARCHIVES="-Wl,-force_load,{tree}/build/platform-sleep-stub/libPlatformSleepStub.a"'
if line in d:
    d = d.replace('# arm64_platform_sleep_hook, which the reused SM8550 ArmCpu driver needs.\n', '')
    d = d.replace(line + '\n', '')
    c.write_text(d)
    print('EXTRA_LD_ARCHIVES removed')
PY

sed -n '1,40p' board.toml
git add -A
git commit -q -m "probe: drop the optional ArmCpu component so the RELEASE reference build can link"
git push origin HEAD:main 2>&1 | tail -2
echo "probe main: $(git ls-remote origin refs/heads/main | cut -f1)"
echo "PROBE_DROP_ARMCPU_DONE"
