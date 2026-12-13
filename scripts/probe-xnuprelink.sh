#!/usr/bin/env bash
# The device-level [components] include replaces the arch list, which also carries XnuPrelink.
set -eu
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/probe-xnuprelink.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
GW=$(ip route | awk '/^default/ {print $3; exit}')
export HTTP_PROXY="http://$GW:7890" HTTPS_PROXY="http://$GW:7890"
export http_proxy="$HTTP_PROXY" https_proxy="$HTTPS_PROXY"
export GIT_TERMINAL_PROMPT=0

for d in UniXNU-chenfeng27 UniXNU-chenfeng27-probe; do
  python3 - "$W/device-repos/$d/board.toml" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
old = 'include = ["ArmDTPlatform", "ArmCpu"]'
new = ('# The device include replaces the arch list: keep XnuPrelink, or kits/XnuPrelink is missing\n'
       '# from the assembled tree and the prelink step cannot run.\n'
       'include = ["ArmDTPlatform", "ArmCpu", "XnuPrelink"]')
if new in t:
    print('already patched', p); raise SystemExit(0)
assert old in t, f'anchor missing in {p}'
p.write_text(t.replace(old, new, 1))
print('components fixed', p)
PY
  cd "$W/device-repos/$d"
  git add board.toml
  if git diff --cached --quiet; then
    echo "$d: no change"
  else
    git commit -q -m "components: keep XnuPrelink (the device list replaces the arch list)"
    git push origin HEAD:main 2>&1 | tail -2
  fi
  echo "$d main: $(git ls-remote origin refs/heads/main | cut -f1)"
done
echo "PROBE_XNUPRELINK_DONE"
