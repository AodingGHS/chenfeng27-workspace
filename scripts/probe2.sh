#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/probe2.log"
mkdir -p "$(dirname "$LOG")"
exec > >(tee "$LOG") 2>&1

echo "whoami: $(whoami)"
echo "id: $(id -u)"
if sudo -n true 2>/dev/null; then echo "sudo -n: OK"; else echo "sudo -n: PASSWORD REQUIRED"; fi
echo "--- apt ---"
apt-cache policy clang 2>/dev/null | head -3
echo "--- proxy env ---"
env | grep -i proxy || echo none
echo "--- git ---"
git --version
echo "--- python ---"
python3 -V
python3 -m venv --help >/dev/null 2>&1 && echo "venv: OK" || echo "venv: MISSING"
python3 -m pip -V 2>&1 | head -1
echo "--- connectivity ---"
curl -sS -o /dev/null -w "github %{http_code} %{time_total}s\n" --max-time 25 https://github.com/Project-Silicium/Mu-Silicium || echo "github FAIL"
