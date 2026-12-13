#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/qemu-fw-link.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

echo "== firmware paths the runner probes =="
grep -n "edk2-aarch64\|AAVMF\|firmware" "$HOME/UniXNU-qemu/scripts/run-qemu.py" | head -10
echo
if [ ! -e /usr/share/qemu/edk2-aarch64-code.fd ]; then
  ln -sf /usr/share/AAVMF/AAVMF_CODE.fd /usr/share/qemu/edk2-aarch64-code.fd
  ln -sf /usr/share/AAVMF/AAVMF_VARS.fd /usr/share/qemu/edk2-aarch64-vars.fd
  echo "symlinked AAVMF as edk2-aarch64"
fi
ls -l /usr/share/qemu/edk2-aarch64-*.fd 2>/dev/null
echo "QEMU_FW_LINK_DONE"
