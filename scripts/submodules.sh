#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/submodules.log"
mkdir -p "$(dirname "$LOG")"
exec > >(tee "$LOG") 2>&1

GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890"
export https_proxy="$http_proxy"
export GIT_TERMINAL_PROMPT=0

cd "$HOME/mu-silicium" || exit 1
echo "== before =="
for d in Silicium-ACPI Silicon/Silicium/OpensslPkg/Library/OpensslLib/openssl; do
  printf '%-60s %s files\n' "$d" "$(find "$d" -type f 2>/dev/null | wc -l)"
  git -C "$d" log --oneline -1 2>&1 | head -1
done

echo "== sync urls =="
git submodule sync --recursive

echo "== update Silicium-ACPI =="
timeout 600 git submodule update --init --depth 1 Silicium-ACPI 2>&1 | tail -10
echo "rc=$?"
echo "== update openssl =="
timeout 1800 git submodule update --init --depth 1 -- Silicon/Silicium/OpensslPkg/Library/OpensslLib/openssl 2>&1 | tail -10
echo "rc=$?"

echo "== after =="
for d in Silicium-ACPI Silicon/Silicium/OpensslPkg/Library/OpensslLib/openssl; do
  printf '%-60s %s files\n' "$d" "$(find "$d" -type f 2>/dev/null | wc -l)"
done
ls Silicium-ACPI/Platforms/Xiaomi 2>/dev/null | head -20
echo "SUBMODULES_DONE"
