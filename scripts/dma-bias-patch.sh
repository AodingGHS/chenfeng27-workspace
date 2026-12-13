#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/dma-bias-patch.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
F="$HOME/chenfeng-local/drivers/NativeUfs/NativeUfs.cpp"
cp -f "$F" "$W/build-logs/NativeUfs.cpp.before-bias"
python3 - "$F" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
if 'native-ufs-dma-bias' in t:
    print('already patched')
    raise SystemExit(0)
old = '    gHost.dma = dma; gHost.virt = virt; gHost.phys = phys; gHost.dmaBytes = bytes;'
new = ('    // chenfeng: the kernel physical addresses on this platform start at the Apple-style DRAM base\n'
       '    // (0x800000000): the buffer above reports 0x8CBEC9000 while the controller and the firmware use\n'
       '    // 0x0CBEC9000.  The controller needs bus addresses, so drop the base once here; every consumer\n'
       '    // below then programs the same, device-visible address.\n'
       '    uint64_t dmaBias = 0;\n'
       '    if (PE_parse_boot_argn ("native-ufs-dma-bias", &dmaBias, sizeof (dmaBias)) && dmaBias &&\n'
       '        dmaBias < phys) {\n'
       '      phys = phys - dmaBias;\n'
       '    }\n'
       + old)
assert old in t
p.write_text(t.replace(old, new, 1))
print('native-ufs-dma-bias added')
PY
grep -n 'native-ufs-dma-bias' "$F" | head -2
echo "DMA_BIAS_PATCH_DONE"
