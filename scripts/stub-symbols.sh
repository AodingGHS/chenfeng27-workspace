#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/stub-symbols.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

F="$HOME/chenfeng-local/drivers/ArmCpu/ArmCpu.cpp"
python3 - "$F" <<'PYEOF'
import sys
p = sys.argv[1]
s = open(p, encoding="utf-8").read()
stub = '''

// ---------------------------------------------------------------------------
// chenfeng first-boot glue.
//
// The iOS kernelcache this kernel is prelinked against exports IOKit's
// IORPCMessageFromMach, because Apple's kernel builds the DriverKit IOKit
// sources (conf/files: "optional iokitcpp"). This build does not, so the
// prelink step finds no native candidate for that symbol and stops. Defining
// it here keeps the export set compatible; nothing in a first boot calls it
// (no user-server kexts are loaded).
#include <IOKit/IORPC.h>

extern "C" IORPCMessage *
IORPCMessageFromMach(IORPCMessageMach *msg, bool reply)
{
	return nullptr;
}
'''
if "IORPCMessageFromMach" in s:
    print("stub already present")
else:
    open(p, "w", encoding="utf-8", newline="\n").write(s + stub)
    print("stub appended")
PYEOF
tail -20 "$F"

echo "== rebuild $(date) =="
export PATH="/opt/unixnu-linux/bin:$PATH"
export UNIXNU_TOOLCHAIN=/opt/unixnu-linux
GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"
cd "$HOME/UniXNU" || exit 1
time ./unixnu build kernel -D "$HOME/UniXNU-chenfeng" --local-drivers "$HOME/chenfeng-local/drivers" -j 16 2>&1 | tail -25
echo "KERNEL_RC=${PIPESTATUS[0]}"
ls -l "$HOME/UniXNU/out/chenfeng/kernel/" 2>/dev/null
echo "STUB_SYMBOLS_DONE $(date)"
