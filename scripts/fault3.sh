#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/fault3.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

export PATH="/opt/unixnu-linux/bin:$PATH"
K="$HOME/UniXNU/out/chenfeng/kernel/kernel.macho"
echo "== physmap constants in the kernel =="
llvm-nm "$K" 2>/dev/null | grep -E " (_physmap_base|_physmap_end|_phystokv|_kvtop)" | head -5
echo
echo "== is the faulting VA inside any prelinked segment? =="
python3 - <<'EOF'
import subprocess, re, struct
K = "/home/sx/UniXNU/out/chenfeng/kernel/kernel.macho"
# list segments via llvm-objdump -h
out = subprocess.run(["llvm-objdump", "-h", K], capture_output=True, text=True).stdout
segs = []
for line in out.splitlines():
    m = re.match(r"\s*\d+\s+(\S+)\s+([0-9a-f]+)\s+([0-9a-f]+)\s+([0-9a-f]+)", line)
    if m:
        segs.append((m.group(1), int(m.group(2), 16), int(m.group(3), 16)))
for name, size, vmaddr in segs[:12]:
    print(f"{name:24} vmaddr {vmaddr:#018x} size {size:#x}")
targets = (0xfffffff806c5e000, 0xfffffff20305d000)
for t in targets:
    hit = [n for n, s, v in segs if v <= t < v + s]
    print(f"{t:#018x} -> {hit or 'not in any segment'}")
EOF
echo "FAULT3_DONE"
