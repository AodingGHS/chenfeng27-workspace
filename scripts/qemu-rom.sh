#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/qemu-rom.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

echo "== where efi-virtio.rom lives =="
apt-cache search ipxe 2>/dev/null | head -5
ls /usr/share/qemu/*.rom 2>/dev/null | head -5 || echo "no roms"
apt-get install -y --no-install-recommends ipxe-qemu 2>&1 | tail -4
echo "rc=$?"
ls /usr/share/qemu/*.rom 2>/dev/null | head -5
ls /usr/share/qemu/efi-virtio.rom 2>/dev/null || find / -name "efi-virtio.rom" 2>/dev/null | head -3
echo "QEMU_ROM_DONE"
