#!/usr/bin/env bash
# fix the driver draft: the stray '{' and the FDT-fail early return (match the original flow)
export LANG=C.UTF-8
O="/mnt/e/新建文件夹 (2)/build-logs/p0-4"
python3 - "$O/UniXNURamDiskDxe.c" <<'PY'
import sys
p = sys.argv[1]
t = open(p).read()
# 1) stray brace after the empty-initrd return
t = t.replace('    DEBUG ((DEBUG_ERROR, "UNIXNURAMDISK: empty initrd 0x%lx-0x%lx\\n", Start, End));\n    return;\n{\n  }\n',
              '    DEBUG ((DEBUG_ERROR, "UNIXNURAMDISK: empty initrd 0x%lx-0x%lx\\n", Start, End));\n    return;\n  }\n')
# 2) FDT failure must return like the original (EFI_SUCCESS), not fall through to PublishInitrd
t = t.replace('''    mDiag.FdtState = UniXNUStateFail;
    DiagFail (UniXNUStageFdt, 0, Dtb);
  } else {''',
'''    mDiag.FdtState = UniXNUStateFail;
    DiagFail (UniXNUStageFdt, 0, Dtb);
    DEBUG ((DEBUG_ERROR, "UNIXNURAMDISK: x0 0x%lx is not a device tree\\n", Dtb));
    return EFI_SUCCESS;
  } else {''')
open(p, 'w').write(t)
print('driver draft fixed')
PY
grep -n 'return;' "$O/UniXNURamDiskDxe.c" | head -20
echo "FIX_DRIVER_DONE"
