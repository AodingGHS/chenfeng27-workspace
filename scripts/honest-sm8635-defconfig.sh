#!/usr/bin/env bash
set -eu
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/honest-sm8635-defconfig.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
GW=$(ip route | awk '/^default/ {print $3; exit}')
export HTTP_PROXY="http://$GW:7890" HTTPS_PROXY="http://$GW:7890"
export http_proxy="$HTTP_PROXY" https_proxy="$HTTPS_PROXY"
export GIT_TERMINAL_PROMPT=0
REPO="$W/device-repos/UniXNU-chenfeng27"
cd "$REPO" || exit 1

python3 - <<'PY'
import pathlib
p = pathlib.Path('board.toml')
t = p.read_text()
old = '"patch_series" = ["arch:patches/xnu/series", "soc:patches/xnu-12377/series", "os:patches/xnu/series", "device:patches/xnu/series"]'
new = '"patch_series" = ["arch:patches/xnu/series", "soc:patches/xnu/series", "os:patches/xnu/series", "device:patches/xnu/series"]'
if new in t:
    print('patch_series already points at the SM8635 series')
else:
    assert old in t, 'patch_series anchor'
    p.write_text(t.replace(old, new, 1))
    print('patch_series: soc:patches/xnu/series')
PY
git add board.toml
git commit -q -m "chenfeng27: the SM8635 SoC patch series lives at soc:patches/xnu/series"
git push origin HEAD:main 2>&1 | tail -2
echo "honest main: $(git ls-remote origin refs/heads/main | cut -f1)"
echo
echo "=== local defconfig (fetches the SM8635 feed) ==="
cd "$HOME/UniXNU" || exit 1
timeout 900 ./unixnu defconfig chenfeng27_defconfig -D "$REPO" 2>&1 | tail -25
echo "defconfig rc=$?"
echo
echo "=== status ==="
./unixnu status --json -D "$REPO" 2>&1 | python3 -c "
import json,sys
raw = sys.stdin.read()
start = raw.find('{')
try:
    data = json.loads(raw[start:])
except Exception:
    print(raw[-800:]); raise SystemExit(0)
print('configured:', data.get('configured'))
print('profiles  :', json.dumps(data.get('profiles', {}), indent=2)[:600])
print('components:', data.get('board', {}).get('components'))
" 2>&1 | head -25
echo "HONEST_SM8635_DEFCONFIG_DONE"
