#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/start-trampoline.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

export PATH="/opt/unixnu-linux/bin:$PATH"
NOCTF="$HOME/UniXNU/out/chenfeng/tree/build/xnu/ios-obj/DEVELOPMENT_ARM64_BCM2837/mach.development.bcm2837.unstripped.noctf"
START=$(llvm-nm "$NOCTF" 2>/dev/null | awk '$3=="_start"{print "0x"$1; exit}')
echo "noctf _start = $START"
python3 - "$START" <<'EOF'
import sys, subprocess
start = int(sys.argv[1], 16)
out = subprocess.run(["llvm-objdump", "-d", "--no-show-raw-insn",
                      f"--start-address={hex(start)}", f"--stop-address={hex(start+0x1a0)}",
                      __import__("os").path.expanduser("~/UniXNU/out/chenfeng/tree/build/xnu/ios-obj/DEVELOPMENT_ARM64_BCM2837/mach.development.bcm2837.unstripped.noctf")],
                     capture_output=True, text=True)
print(out.stdout[-4000:])
EOF
echo "START_TRAMPOLINE_DONE"
