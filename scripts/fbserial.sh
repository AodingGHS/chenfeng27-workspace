#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/fbserial.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

cd "$HOME/mu-silicium/Platforms/Xiaomi/chenfengPkg" || exit 1
python3 - <<'EOF'
p = "chenfeng.dsc"
s = open(p, encoding="utf-8").read()
anchor = "  UniXNULib|UniXNUPkg/Library/UniXNULib/UniXNULib.inf\n"
add = "  # 屏幕日志：DEBUG 构建的 DEBUG() 直接画到 framebuffer（无 UART 的板子靠它）\n  SerialPortLib|Silicon/Silicium/SiliciumPkg/Library/FrameBufferSerialPortLib/FrameBufferSerialPortLib.inf\n"
if "FrameBufferSerialPortLib" in s:
    print("already mapped")
elif anchor in s:
    s = s.replace(anchor, anchor + add, 1)
    open(p, "w", encoding="utf-8", newline="\n").write(s)
    print("SerialPortLib -> framebuffer")
else:
    print("anchor missing")
EOF
grep -n -A5 "UniXNU shared libraries" chenfeng.dsc
echo "FBSERIAL_DONE"
