#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/qemu-check.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

echo "== installed? =="
command -v qemu-system-aarch64 || echo "qemu-system-aarch64: MISSING"
ls /usr/share/AAVMF 2>/dev/null | head -5 || echo "AAVMF: MISSING"
echo "== apt candidates =="
apt-cache policy qemu-system-arm qemu-efi-aarch64 2>/dev/null | grep -E "^[a-z0-9-]+:|Candidate:" | head -10
echo "== disk =="
df -h / | tail -1
echo "QEMU_CHECK_DONE"
