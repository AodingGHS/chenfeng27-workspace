#!/usr/bin/env bash
# Install TWRP/AOSP build dependencies inside WSL. Run as root:
#   wsl -u root -e bash "/mnt/e/新建文件夹 (2)/scripts/twrp-02-deps.sh"
set -u
export DEBIAN_FRONTEND=noninteractive

echo "== apt sources =="
grep -hE '^(URIs|deb )' /etc/apt/sources.list /etc/apt/sources.list.d/*.sources 2>/dev/null | head -5

apt-get update -qq

# Modern names first; the legacy list is best-effort (some are gone in 26.04).
CORE="bc bison build-essential ccache curl flex g++ git gnupg gperf imagemagick \
libelf-dev libncurses-dev libssl-dev libxml2 libxml2-utils lz4 lzop rsync schedtool \
squashfs-tools unzip xsltproc zip zlib1g-dev python3 python3-pip wget file \
android-sdk-libsparse-utils"
LEGACY="lib32z1-dev lib32ncurses5-dev gcc-multilib g++-multilib libsdl1.2-dev pngcrush liblz4-tool"

echo "== installing core deps =="
for p in $CORE; do
  apt-get install -y -qq --no-install-recommends "$p" || echo "WARN: $p unavailable"
done

echo "== legacy (best effort) =="
for p in $LEGACY; do
  apt-get install -y -qq --no-install-recommends "$p" >/dev/null 2>&1 || echo "skip $p"
done

echo "== java =="
if ! command -v javac >/dev/null 2>&1; then
  for j in openjdk-17-jdk-headless openjdk-21-jdk-headless default-jdk-headless; do
    apt-get install -y -qq --no-install-recommends "$j" && break
  done
fi
java -version 2>&1 | head -2 || true

echo "== ccache/repo =="
mkdir -p "$HOME/bin"
if [ ! -x "$HOME/bin/repo" ]; then
  curl -fsSL https://storage.googleapis.com/git-repo-downloads/repo -o "$HOME/bin/repo" && chmod +x "$HOME/bin/repo"
fi
"$HOME/bin/repo" --version || true
echo "== done =="
