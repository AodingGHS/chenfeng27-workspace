#!/usr/bin/env bash
set -eu
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/finalize-phase2.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
GW=$(ip route | awk '/^default/ {print $3; exit}')
export HTTP_PROXY="http://$GW:7890" HTTPS_PROXY="http://$GW:7890"
export GIT_TERMINAL_PROMPT=0

echo "=== device repo: chenfeng27.dts ==="
cd "$W/device-repos/UniXNU-chenfeng27"
git add dts/chenfeng27.dts
git -c user.name="chenfeng27" -c user.email="chenfeng27@localhost" commit -q -m \
  "chenfeng27: fix the /memory node size to 8 GiB (0x200000000, was 512 MiB)"
git push origin main 2>&1 | tail -1
echo "device main: $(git ls-remote origin refs/heads/main | cut -f1)"

echo
echo "=== workspace repo: checks + artifacts ==="
cd "$W"
git add ios27/check_adt_memory.py ios27/check_loader_layout.py \
        build-logs/sm8635/ios-27.0.1-24A446/hardware-reference-refresh.json \
        build-logs/sm8635/ios-27.0.1-24A446/kernel-macho-layout.json \
        build-logs/sm8635/ios-27.0.1-24A446/loader-layout.json
git -c user.name="chenfeng27" -c user.email="chenfeng27@localhost" commit -q -m \
  "phase2: verify the loader quaternion (physBase/memSize/memSizeActual/topOfKernelData) and fix the 8 GiB window"
git push origin main 2>&1 | tail -1
echo "workspace main: $(git ls-remote origin refs/heads/main | cut -f1)"

echo
echo "=== final regression ==="
cd "$W"
python3 -B -m unittest discover -s ios27 -p 'test_*.py' 2>&1 | tail -3
for s in check_sm8635 check_adt_memory check_selection check_loader_layout; do
  python3 -B "ios27/$s.py" > /dev/null 2>&1 && echo "$s: exit 0" || echo "$s: exit NON-ZERO"
done
echo "FINALIZE_PHASE2_DONE"
