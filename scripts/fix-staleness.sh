#!/usr/bin/env bash
set -eu
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/fix-staleness.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
GW=$(ip route | awk '/^default/ {print $3; exit}')
export HTTP_PROXY="http://$GW:7890" HTTPS_PROXY="http://$GW:7890"
export GIT_TERMINAL_PROMPT=0
GH="$HOME/.local/bin/gh"
CI="$W/build-logs/ci-macos"

echo "=== 1) save the green iPhone log (acceptance artifact) ==="
if grep -q 'ios-27.0.1-24A446' "$CI/run.log" 2>/dev/null; then
  cp -f "$CI/run.log" "$CI/iphone-24A446-green.log"
  echo "saved iphone-24A446-green.log ($(wc -l < "$CI/iphone-24A446-green.log") lines)"
else
  echo "run.log is not the green iPhone log; nothing to save"
fi

echo
echo "=== 2) restore the historical iPad log as run.log (the check's default) ==="
"$GH" run view 49113161355 -R AodingGHS/UniXNU --log 2>/dev/null > "$CI/run.log"
echo "run.log: $(wc -l < "$CI/run.log") lines"
grep -q 'ipados-27.0.1-24A446\|iPad17' "$CI/run.log" && echo "restored iPad log" || echo "WARNING: run.log does not look like the iPad log"

echo
echo "=== 3) bump feeds.toml to the latest sm8635-common ==="
DEV="$W/device-repos/UniXNU-chenfeng27"
SOC_HEAD=$(git -C "$W/device-repos/UniXNU-sm8635-common" rev-parse HEAD)
echo "soc HEAD: $SOC_HEAD"
python3 - "$DEV/feeds.toml" "$SOC_HEAD" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1]); head = sys.argv[2]
t = p.read_text()
import re
t, n = re.subn(r'commit = "[0-9a-f]{40}"', f'commit = "{head}"', t)
assert n == 1, f'expected 1 pin, got {n}'
p.write_text(t)
print(f'feeds.toml pin -> {head[:12]}')
PY

cd "$DEV"
git add feeds.toml
git -c user.name="chenfeng27" -c user.email="chenfeng27@localhost" commit -q -m \
  "chenfeng27: advance the sm8635 feed pin to d7b53b9 (xnu-12377 series + README)"
git push origin main 2>&1 | tail -1
echo "device main: $(git ls-remote origin refs/heads/main | cut -f1)"
echo "FIX_STALENESS_DONE"
