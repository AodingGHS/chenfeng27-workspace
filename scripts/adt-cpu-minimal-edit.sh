#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/adt-cpu-minimal-edit.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
D="$HOME/UniXNU-chenfeng/scripts/make-chenfeng-adt.py"
cp -f "$D" "$W/build-logs/make-chenfeng-adt.py.before-min"

python3 - "$D" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
old = '''def cpu_nodes(cpu_regs):
    nodes = []
    for index, reg in enumerate(cpu_regs):
        nodes.append(node('cpu%d' % index, [
            ('state', b'running\\0' if index == 0 else b'waiting\\0'),
            ('reg', struct.pack('<I', reg)),
            ('device_type', b'cpu\\0'),
            ('compatible', cpu_compatible(reg)),
            ('timebase-frequency', struct.pack('<I', TIMEBASE)),
            # The logical id of the core and the cluster it belongs to.  One
            # homogeneous cluster: the board DT numbers the cores by affinity
            # only, and the topology follows the affinity value.
            ('cpu-id', struct.pack('<I', index)),
            ('cluster-id', struct.pack('<I', 0)),
            ('cluster-type', struct.pack('<I', 0)),
            ('die-cluster-id', struct.pack('<I', 0)),
            ('cluster-core-id', struct.pack('<I', index)),
            ('l2-cache-id', struct.pack('<I', index)),
            ('l3-cache-id', struct.pack('<I', 0)),
        ]))
    return nodes
'''
new = '''def cpu_nodes(cpu_regs):
    """The minimal, non-Apple CPU node shape.

    AppleARMPlatform's AppleARMCPU.cpp:111 ("CPU configuration in device tree
    is invalid") validates the Apple-style topology keys -- cpu-id, cluster-id,
    cluster-type, die-cluster-id, cluster-core-id, l2-cache-id, l3-cache-id --
    against the cluster layout it derives from the affinity in reg.  A
    Snapdragon big.LITTLE layout with every core in cluster 0 does not survive
    that cross-check, and the boot panics in the kext world.

    A node without those keys is not the Apple CPU description at all, so the
    check is not applied: this is the shape the QEMU armvirt ADT uses, where
    the same kext boots past the check.  The kernel's own topology parser
    (ml_parse_cpu_topology) falls back to the affinity value when the keys are
    absent.
    """
    nodes = []
    for index, reg in enumerate(cpu_regs):
        nodes.append(node('cpu%d' % index, [
            ('state', b'running\\0' if index == 0 else b'waiting\\0'),
            ('reg', struct.pack('<I', reg)),
            ('device_type', b'cpu\\0'),
            ('compatible', cpu_compatible(reg)),
            ('timebase-frequency', struct.pack('<I', TIMEBASE)),
        ]))
    return nodes
'''
assert old in t, 'cpu_nodes block not found'
p.write_text(t.replace(old, new, 1))
print('cpu_nodes: Apple-style topology keys dropped (QEMU shape)')
PY

echo "sha256: $(sha256sum "$D")"
echo "--- new cpu_nodes ---"
sed -n '/^def cpu_nodes/,/^    return nodes/p' "$D"
echo "ADT_CPU_MINIMAL_EDIT_DONE"
