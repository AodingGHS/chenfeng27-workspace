#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/armcpu-string-context.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
python3 - "$HOME/UniXNU/out/ipsw/21H461/kernelcache.decompressed" <<'PY'
import pathlib, sys
data = pathlib.Path(sys.argv[1]).read_bytes()
off = data.find(b'CPU configuration in device tree is invalid')
print('offset %#x' % off)
chunk = data[off - 512:off + 512]
text = ''.join(chr(b) if 32 <= b < 127 else ('\n' if b == 0 else '.') for b in chunk)
print('---- 512 bytes before / after (dots = non-printable) ----')
print(text)
PY
echo "ARMCPU_STRING_CONTEXT_DONE"
