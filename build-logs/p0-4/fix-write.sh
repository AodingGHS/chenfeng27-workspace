#!/usr/bin/env bash
# fix the RamBlockWrite signature (EFI_BLOCK_WRITE takes a non-const buffer)
export LANG=C.UTF-8
S=/home/sx/chenfeng-local/p04diag
python3 - "$S/package/UniXNUPkg/Driver/UniXNURamDiskDxe/UniXNURamDiskDxe.c" <<'PY'
import sys
p = sys.argv[1]
t = open(p).read()
old = '''RamBlockWrite (
  IN EFI_BLOCK_IO_PROTOCOL  *This,
  IN UINT32                  MediaId,
  IN EFI_LBA                 Lba,
  IN UINTN                   BufferSize,
  IN CONST VOID             *Buffer
  )'''
new = '''RamBlockWrite (
  IN EFI_BLOCK_IO_PROTOCOL  *This,
  IN UINT32                  MediaId,
  IN EFI_LBA                 Lba,
  IN UINTN                   BufferSize,
  IN VOID                   *Buffer
  )'''
if old in t:
    t = t.replace(old, new)
    open(p, 'w').write(t)
    print('RamBlockWrite fixed')
else:
    print('pattern not found')
PY
