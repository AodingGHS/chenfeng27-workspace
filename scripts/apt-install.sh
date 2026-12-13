#!/usr/bin/env bash
export LANG=C.UTF-8
export DEBIAN_FRONTEND=noninteractive
LOG="/mnt/e/新建文件夹 (2)/build-logs/apt-install.log"
mkdir -p "$(dirname "$LOG")"
exec > >(tee "$LOG") 2>&1
set -x

cp -n /etc/apt/sources.list.d/ubuntu.sources /etc/apt/sources.list.d/ubuntu.sources.bak
sed -i 's|http://archive.ubuntu.com/ubuntu/|https://mirrors.tuna.tsinghua.edu.cn/ubuntu/|g; s|http://security.ubuntu.com/ubuntu/|https://mirrors.tuna.tsinghua.edu.cn/ubuntu/|g' /etc/apt/sources.list.d/ubuntu.sources
set +x
echo "== sources now =="
grep -E '^(URIs|Suites)' /etc/apt/sources.list.d/ubuntu.sources

apt-get update -y
apt-get install -y --no-install-recommends \
  clang lld llvm nasm acpica-tools uuid-dev build-essential \
  python3-venv python3-pip unzip zip xz-utils bc bison flex libssl-dev \
  device-tree-compiler dosfstools mtools ca-certificates curl git

echo "== versions =="
clang --version | head -2
ld.lld --version
nasm -v
iasl -v | head -3
dtc --version
python3 -V
echo "APT_DONE=$?"
