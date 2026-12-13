#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/probe3.log"
mkdir -p "$(dirname "$LOG")"
exec > >(tee "$LOG") 2>&1

echo "id=$(id -u) user=$(whoami)"
echo "--- apt sources ---"
grep -rhs '^deb ' /etc/apt/sources.list /etc/apt/sources.list.d/ 2>/dev/null | head -10
ls /etc/apt/sources.list.d/ 2>/dev/null
echo "--- pypi ---"
curl -sS -o /dev/null -w "pypi.org %{http_code} %{time_total}s\n" --max-time 12 https://pypi.org/simple/ || echo "pypi FAIL"
curl -sS -o /dev/null -w "files.pythonhosted %{http_code} %{time_total}s\n" --max-time 12 https://files.pythonhosted.org/ || echo "pythonhosted FAIL"
echo "--- mirrors ---"
for m in https://mirrors.aliyun.com https://mirrors.tuna.tsinghua.edu.cn https://registry.npmmirror.com; do
  printf '%-45s ' "$m"
  curl -sS -o /dev/null -w "%{http_code} %{time_total}s\n" --max-time 10 "$m" || echo FAIL
done
