#!/usr/bin/env bash
# Fix the two trivially-correct high findings:
#   H2: feeds.toml sm8635 pin e1bedbd -> 1de4265 (this round's UFS/SMMU commit)
#   H4: patches/xnu-12377/series references a patch that only exists under patches/xnu/
set -eu
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/fix-h2-h4.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
GW=$(ip route | awk '/^default/ {print $3; exit}')
export HTTP_PROXY="http://$GW:7890" HTTPS_PROXY="http://$GW:7890"
export http_proxy="$HTTP_PROXY" https_proxy="$HTTPS_PROXY"
export GIT_TERMINAL_PROMPT=0
DEV="$W/device-repos/UniXNU-chenfeng27"
SOC="$W/device-repos/UniXNU-sm8635-common"

echo "===== H2: feeds.toml pin ====="
python3 - "$DEV/feeds.toml" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
old = 'commit = "e1bedbdcc8aad41e8e9674b2ead170bf068bdd24"'
new = 'commit = "1de4265cf876a07edec14e44fe09ebf7a0d81340"'
assert old in t, 'pin anchor missing'
t = t.replace(old, new, 1)
p.write_text(t)
print('feeds.toml pin -> 1de4265')
PY

echo
echo "===== H4: copy the context patch into patches/xnu-12377/ ====="
cp -f "$SOC/patches/xnu/sm8635-boot-progress-context.patch" \
       "$SOC/patches/xnu-12377/sm8635-boot-progress-context.patch"
ls -l "$SOC/patches/xnu-12377/"

echo
echo "===== commit + push sm8635-common ====="
cd "$SOC"
git add patches/xnu-12377/sm8635-boot-progress-context.patch
git -c user.name="chenfeng27" -c user.email="chenfeng27@localhost" commit -q -m \
  "sm8635: ship the boot-progress context patch under patches/xnu-12377 as its series references"
git push origin main 2>&1 | tail -1
echo "soc main: $(git ls-remote origin refs/heads/main | cut -f1)"

echo
echo "===== commit + push chenfeng27 ====="
cd "$DEV"
git add feeds.toml
git -c user.name="chenfeng27" -c user.email="chenfeng27@localhost" commit -q -m \
  "chenfeng27: advance the sm8635 feed pin to the UFS/SMMU commit (1de4265)"
git push origin main 2>&1 | tail -1
echo "device main: $(git ls-remote origin refs/heads/main | cut -f1)"
echo "FIX_H2_H4_DONE"
