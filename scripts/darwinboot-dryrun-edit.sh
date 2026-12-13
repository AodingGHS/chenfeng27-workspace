#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/darwinboot-dryrun-edit.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
F="$HOME/UniXNU/drivers/DarwinBoot/DarwinBootPkg/Driver/DarwinBoot.c"
cp -f "$F" "$W/build-logs/DarwinBoot.c.before-dryrun"

python3 - "$F" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()

# progress prints + a compile-time switch so we can first prove where it stops
old_head = '''  Handles = NULL;
  Count   = 0;
  Status  = gBS->LocateHandleBuffer (ByProtocol, &gEfiPartitionInfoProtocolGuid, NULL, &Count, &Handles);
'''
new_head = '''  Print (L"DARWINBOOT: fastboot arm: looking for misc\\n");
  Handles = NULL;
  Count   = 0;
  Status  = gBS->LocateHandleBuffer (ByProtocol, &gEfiPartitionInfoProtocolGuid, NULL, &Count, &Handles);
  if (!EFI_ERROR (Status)) {
    Print (L"DARWINBOOT: fastboot arm: %lu partition(s)\\n", (UINT64)Count);
  }
'''
assert old_head in t
t = t.replace(old_head, new_head, 1)

old_found = '''    Size   = BlockIo->Media->BlockSize;
    Sector = AllocatePool (Size);
'''
new_found = '''    Print (L"DARWINBOOT: misc found, %lu blocks of %lu bytes, write=%d\\n",
           (UINT64)BlockIo->Media->LastBlock + 1, (UINT64)BlockIo->Media->BlockSize, DARWIN_FASTBOOT_WRITE);
#if !DARWIN_FASTBOOT_WRITE
    break;
#endif
    Size   = BlockIo->Media->BlockSize;
    Sector = AllocatePool (Size);
'''
assert old_found in t
t = t.replace(old_found, new_found, 1)

# the switch itself, above the function
old_proto = 'STATIC VOID DarwinArmFastboot (VOID);\n'
new_proto = ('STATIC VOID DarwinArmFastboot (VOID);\n'
             '#ifndef DARWIN_FASTBOOT_WRITE\n'
             '// 0: only locate and report the misc partition; 1: also write the one-shot\n'
             '// "bootonce-bootloader" command so the next reset lands in fastboot.\n'
             '#define DARWIN_FASTBOOT_WRITE 0\n'
             '#endif\n')
assert old_proto in t
t = t.replace(old_proto, new_proto, 1)

p.write_text(t)
print('added progress prints and DARWIN_FASTBOOT_WRITE=0')
PY

echo "=== the arming function now ==="
sed -n '/^DARWIN_FASTBOOT_WRITE 0/,/^}/p' "$F" | head -80
echo "DARWINBOOT_DRYRUN_EDIT_DONE"
