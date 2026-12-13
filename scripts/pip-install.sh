#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/pip.log"
mkdir -p "$(dirname "$LOG")"
exec > >(tee "$LOG") 2>&1

cd "$HOME/mu-silicium" || exit 1
echo "== pip-requirements.txt =="
cat pip-requirements.txt
echo "== venv =="
python3 -m venv .venv
. .venv/bin/activate
python -V
python -m pip install -i https://pypi.tuna.tsinghua.edu.cn/simple -U pip setuptools wheel 2>&1 | tail -5
echo "== requirements =="
python -m pip install -i https://pypi.tuna.tsinghua.edu.cn/simple -r pip-requirements.txt 2>&1 | tail -40
echo "== stuart present? =="
command -v stuart_setup || echo "stuart_setup MISSING"
python -m pip list 2>/dev/null | grep -i -E 'edk2|mu|stuart' || true
echo "PIP_DONE"
