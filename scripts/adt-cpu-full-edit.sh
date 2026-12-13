#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/adt-cpu-full-edit.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
D="$HOME/UniXNU-chenfeng/scripts/make-chenfeng-adt.py"
cp -f "$D" "$W/build-logs/make-chenfeng-adt.py.before-full"

python3 - "$D" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()

start = t.index('def cpu_nodes(cpu_regs):')
end = t.index('def main():')
old = t[start:end]

new = '''def cpu_nodes(cpu_regs):
    """CPU nodes with the property set AppleARMPlatform's AppleARMCPU wants.

    AppleARMCPU::_validateConfiguration() (in the iPad's AppleARMPlatform
    kext, "CPU configuration in device tree is invalid" @AppleARMCPU.cpp:111)
    reads these properties per CPU node and rejects the boot when one is
    missing or has the wrong length:

        reg                 4 bytes   the MPIDR affinity
        reg-private         8 bytes
        l2-access-penalty   4 bytes
        cluster-type        1 byte    'E' or 'P'
        l2-cache-id         4 bytes
        l3-cache-id         4 bytes
        l2-cache-size       4 bytes
        l3-cache-size       4 bytes
        no-aic-ipi-required present   (no AIC IPI on this core)
        cpu-id              4 bytes   (falls back to reg when absent)

    and on the /cpus node itself

        max_cpus            4 bytes   non-zero

    `interrupts` is optional (the validator skips it when absent).  The
    lengths above are the constants the kext compares getLength() with; the
    values are ours because the silicon is a Snapdragon, not an Apple SoC.
    """
    nodes = []
    clusters = 0
    seen = set()
    for index, reg in enumerate(cpu_regs):
        cluster = reg >> 8
        if cluster not in seen:
            seen.add(cluster)
            clusters += 1
        performance = b'arm,cortex-a520\\0' != cpu_compatible(reg)
        nodes.append(node('cpu%d' % index, [
            ('state', b'running\\0' if index == 0 else b'waiting\\0'),
            ('reg', struct.pack('<I', reg)),
            ('reg-private', struct.pack('<Q', 0)),
            ('device_type', b'cpu\\0'),
            ('compatible', cpu_compatible(reg)),
            ('timebase-frequency', struct.pack('<I', TIMEBASE)),
            ('cpu-id', struct.pack('<I', index)),
            ('cluster-id', struct.pack('<I', cluster)),
            ('cluster-type', b'P' if performance else b'E'),
            ('die-cluster-id', struct.pack('<I', 0)),
            ('cluster-core-id', struct.pack('<I', index)),
            ('l2-cache-id', struct.pack('<I', cluster)),
            ('l3-cache-id', struct.pack('<I', 0)),
            ('l2-cache-size', struct.pack('<I', 0x200000)),
            ('l3-cache-size', struct.pack('<I', 0x0)),
            ('l2-access-penalty', struct.pack('<I', 0x1e)),
            ('no-aic-ipi-required', struct.pack('<I', 1)),
        ]))
    return nodes


'''
t = t[:start] + new + t[end:]

old_cpus = "    cpus = node('cpus', children=cpu_nodes(cpu_regs))\n"
new_cpus = "    cpus = node('cpus', [('max_cpus', struct.pack('<I', len(cpu_regs)))], children=cpu_nodes(cpu_regs))\n"
assert old_cpus in t, 'cpus node line not found'
t = t.replace(old_cpus, new_cpus, 1)
p.write_text(t)
print('cpu_nodes rewritten with the full Apple property set; max_cpus added to /cpus')
PY

echo "sha256: $(sha256sum "$D")"
python3 - "$D" --dry-run 2>/dev/null || true
echo "ADT_CPU_FULL_EDIT_DONE"
