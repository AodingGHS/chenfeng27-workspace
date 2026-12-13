#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/fault-disasm.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
export PATH="/opt/unixnu-linux/bin:$PATH"
K="$HOME/UniXNU/out/chenfeng/kernel/kernel.macho"
RUN="$W/build-logs/run"
mkdir -p "$RUN"

python3 - "$K" 0xfffffff004a0a9c0 0xfffffff004a0ac20 > "$RUN/fwords.txt" <<'PY'
import pathlib, struct, sys
sys.path.insert(0, '/home/sx/UniXNU/out/chenfeng/tree/kits/NativePrelink')
import native_prelink as np
data = pathlib.Path(sys.argv[1]).read_bytes()
start, stop = int(sys.argv[2], 0), int(sys.argv[3], 0)
meta = np.macho(data)
off = np.backed_offset(meta['segments'], start, stop - start, len(data))
blob = data[off:off + (stop - start)]
for i in range(0, len(blob) - 3, 4):
    print(', '.join('0x%02x' % b for b in blob[i:i + 4]))
PY
llvm-mc --disassemble -triple=aarch64 < "$RUN/fwords.txt" 2>/dev/null | grep -v '^\.' > "$RUN/fout.txt"
python3 - <<'PY'
import pathlib
base = 0xfffffff004a0a9c0
pc = 0xfffffff004a0ab5c
lines = [l.strip() for l in pathlib.Path('/mnt/e/新建文件夹 (2)/build-logs/run/fout.txt').read_text().splitlines() if l.strip()]
for i, ins in enumerate(lines):
    va = base + i * 4
    mark = '   <== fault pc' if va == pc else ''
    print('%012x: %-40s%s' % (va, ins, mark))
PY
echo "FAULT_DISASM_DONE"
