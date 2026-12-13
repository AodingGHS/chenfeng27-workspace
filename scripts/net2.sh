#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/net2.log"
mkdir -p "$(dirname "$LOG")"
exec > >(tee "$LOG") 2>&1

for U in https://github.com/ https://codeload.github.com/ https://raw.githubusercontent.com/ https://objects.githubusercontent.com/; do
  printf '%-45s ' "$U"
  curl -sS -o /dev/null -w "%{http_code} %{time_total}s\n" --max-time 12 "$U" || echo FAIL
done

echo "--- git ls-remote (direct) ---"
timeout 40 git ls-remote --heads https://github.com/Project-Silicium/Mu-Silicium.git main 2>&1 | head -3 || echo "ls-remote FAIL"

echo "--- root check ---"
echo "user as root: $([ "$(id -u)" = 0 ] && echo yes || echo no)"
