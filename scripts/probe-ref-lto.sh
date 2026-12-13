#!/usr/bin/env bash
# sheng passes --lto to the RELEASE reference build; try the same before anything heavier.
set -eu
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/probe-ref-lto.log"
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
old = '"build-fileset-release-reference.py --tree .",'
new = '"build-fileset-release-reference.py --tree . --lto",'
if new in t:
    print('already --lto'); raise SystemExit(0)
assert old in t
p.write_text(t.replace(old, new, 1))
print('archive updated to --lto')
PY
git add board.toml
git commit -q -m "probe: build the fileset reference with --lto, as the sheng board does"
git push origin HEAD:main 2>&1 | tail -2
echo "probe main: $(git ls-remote origin refs/heads/main | cut -f1)"
echo "PROBE_REF_LTO_DONE"
