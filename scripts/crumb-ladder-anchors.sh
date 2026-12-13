#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/crumb-ladder-anchors.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
export PATH="/opt/unixnu-linux/bin:$PATH"
N="$HOME/UniXNU/out/chenfeng/tree/build/xnu/ios-obj/DEVELOPMENT_ARM64_BCM2837/mach.development.bcm2837.unstripped.noctf"
echo "=== C site and the MMU enable ==="
llvm-objdump -d --start-address=0xfffffff0074263f0 --stop-address=0xfffffff007426440 "$N" 2>&1 | tail -30
echo
echo "=== mmu enable address ==="
llvm-objdump -d --start-address=0xfffffff00742605c --stop-address=0xfffffff00742705c "$N" 2>/dev/null | grep "msr.*SCTLR_EL1"
echo
echo "=== hashes ==="
sha256sum "$HOME/UniXNU/out/chenfeng/payload/payload.img"
sha256sum "$W/out/vendor_boot-chenfeng-ipad-ladder.img"
sha256sum "$W/out/Mu-chenfeng-crumb.img"
echo "CRUMB_LADDER_ANCHORS_DONE"
