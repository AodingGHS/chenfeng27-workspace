#!/usr/bin/env bash
set -eu
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/probe-drop-armcpu2.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
GW=$(ip route | awk '/^default/ {print $3; exit}')
export HTTP_PROXY="http://$GW:7890" HTTPS_PROXY="http://$GW:7890"
export http_proxy="$HTTP_PROXY" https_proxy="$HTTPS_PROXY"
export GIT_TERMINAL_PROMPT=0
cd "$W/device-repos/UniXNU-chenfeng27-probe" || exit 1
python3 - <<'PY'
import pathlib
p = pathlib.Path('board.toml')
t = p.read_text()
if '  "component:ArmCpu",\n' not in t:
    print('no ArmCpu archive entry'); raise SystemExit(0)
t = t.replace('  "component:ArmCpu",\n', '')
p.write_text(t)
print('component:ArmCpu archive entry removed')
PY
grep -n 'archives' -A 10 board.toml | head -14
git add board.toml
git commit -q -m "probe: drop the component:ArmCpu archive marker too"
git push origin HEAD:main 2>&1 | tail -2
echo "probe main: $(git ls-remote origin refs/heads/main | cut -f1)"
echo "PROBE_DROP_ARMCPU2_DONE"
