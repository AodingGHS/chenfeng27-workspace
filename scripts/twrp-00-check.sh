#!/usr/bin/env bash
# Probe the WSL build environment for a TWRP build (twrp-14 / twrp-12.1).
set -u
echo "== os =="
. /etc/os-release && echo "$PRETTY_NAME"
echo "== cpu/mem/swap/disk =="
nproc
free -g | sed -n '1,3p'
swapon --show || echo "(no swap)"
df -h / | tail -1
echo "== tools =="
for t in repo python3 git java javac ccache make unzip zip lz4 bc bison flex gperf; do
  printf '%-8s %s\n' "$t" "$(command -v "$t" || echo MISSING)"
done
echo "== java version =="
java -version 2>&1 | head -2
echo "== apt packages =="
need="bc bison build-essential ccache curl flex g++-multilib gcc-multilib git gnupg gperf imagemagick lib32ncurses5-dev lib32readline-dev lib32z1-dev libelf-dev liblz4-tool libncurses5 libncurses5-dev libsdl1.2-dev libssl-dev libxml2 libxml2-utils lzop pngcrush rsync schedtool squashfs-tools xsltproc zip zlib1g-dev"
for p in $need; do
  dpkg -s "$p" >/dev/null 2>&1 || echo "MISS $p"
done
echo "== sudo =="
sudo -n true 2>/dev/null && echo "passwordless sudo OK" || echo "sudo needs password"
echo "== network =="
timeout 15 curl -sSI https://github.com | head -1
timeout 20 git ls-remote https://github.com/minimal-manifest-twrp/platform_manifest_twrp_aosp twrp-14 | head -2
