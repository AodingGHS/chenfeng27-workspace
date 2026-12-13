#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/unixnu-clone.log"
mkdir -p "$(dirname "$LOG")"
exec > >(tee "$LOG") 2>&1

GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890" GIT_TERMINAL_PROMPT=0
cd "$HOME" || exit 1

for repo in UniXNU/UniXNU UniXNU/UniXNU-peridot UniXNU/UniXNU-shennong; do
  name=$(basename "$repo")
  if [ -d "$HOME/$name" ]; then
    echo "== $name exists =="
    continue
  fi
  echo "== clone $repo =="
  timeout 300 git clone --depth 1 "https://github.com/$repo.git" "$HOME/$name" 2>&1 | tail -5
  echo "rc=$?"
done

echo "== layout =="
for d in UniXNU UniXNU-peridot UniXNU-shennong; do
  if [ -d "$HOME/$d" ]; then
    echo "--- $d ---"
    ls "$HOME/$d" | head -25
  fi
done

echo "== unixnu cli =="
if [ -f "$HOME/UniXNU/unixnu" ]; then
  head -5 "$HOME/UniXNU/unixnu"
  ls "$HOME/UniXNU" | head -30
fi
if [ -d "$HOME/UniXNU/package/UniXNUPkg" ]; then
  echo "-- package tree --"
  find "$HOME/UniXNU/package" -maxdepth 3 -type d | head -30
fi
if [ -d "$HOME/UniXNU/drivers" ]; then
  echo "-- drivers --"
  find "$HOME/UniXNU/drivers" -maxdepth 3 -type d | head -20
fi
echo "UNIXNU_CLONE_DONE"
