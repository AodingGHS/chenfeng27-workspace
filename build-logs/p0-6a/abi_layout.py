#!/usr/bin/env python3
"""P0-6A: build two header versions (v1 = diag2 baseline, v2 = diag5) and emit an ABI table.

v1 = diag2-era: UNIXNU_DIAG_TRACE without the six P0-6 filesystem fields.
v2 = current: with the six fields inserted before FirstFailStage.
"""
import pathlib
import re
import subprocess

W = pathlib.Path('/mnt/e/新建文件夹 (2)')
O = W / 'build-logs/p0-6a'
H = O / 'headers'
H.mkdir(parents=True, exist_ok=True)

SRC = pathlib.Path('/home/sx/chenfeng-local/p04diag/package/UniXNUPkg/Include/Protocol/UniXNUDiag.h')
t = SRC.read_text()

fs_block = '''  // ---- filesystem detail (P0-6) ----
  UINT32  RamHandleFound;   ///< our vendor DevicePath handle exists
  UINT32  RamSfs;           ///< SimpleFileSystem sits on that handle
  UINT32  SfsTotal;         ///< SimpleFileSystem volumes enumerated
  UINT32  SfsFromFv;        ///< ... whose first device-path node is media/FV
  UINT32  SfsFromBlock;     ///< ... whose first node is a hardware/messaging device
  UINT32  SfsUnknown;       ///< ... anything else

'''
assert fs_block in t, 'filesystem block not found in the current header'
v2 = t
v1 = t.replace(fs_block, '')
(H / 'UniXNUDiag.v1.h').write_text(v1)
(H / 'UniXNUDiag.v2.h').write_text(v2)
print('wrote v1 (diag2 baseline) and v2 (diag5)')

# emit a probe program that prints sizes/offsets for both
probe = r'''
#include <stdio.h>
#include <stddef.h>
#include <Uefi.h>
#include "HDR"

#define P(f) printf("  %-18s off=%4zu  size=%2zu\n", #f, offsetof(UNIXNU_DIAG_TRACE, f), sizeof(((UNIXNU_DIAG_TRACE*)0)->f))
#define P64(f) printf("  %-18s off=%4zu  size=%2zu\n", #f, offsetof(UNIXNU_DIAG_TRACE, f), sizeof(((UNIXNU_DIAG_TRACE*)0)->f))

int main(void) {
  printf("sizeof(UNIXNU_DIAG_TRACE) = %zu\n", sizeof(UNIXNU_DIAG_TRACE));
  printf("sizeof(UNIXNU_DIAG_PROTOCOL) = %zu\n", sizeof(UNIXNU_DIAG_PROTOCOL));
  P(Signature); P(Revision); P(BuildId);
  P(HobState); P(HobX0); P(HobBytes);
  P(InitrdState); P(InitrdBytes);
  P(FormatKind); P(LogicalBytes); P(ChunkCount);
  P(LocateState); P(GetInfoState); P(DecompressState); P(FirstFailChunk); P(FirstFailStatus); P(FirstFailReason);
  P(BlockIoState); P(LastBlock);
  P(VolumesSeen); P(SourceKind); P(EntryCount);
  P(FirstFailStage); P(FirstFailId); P(FirstFailCode);
  P(TracePresent); P(Truncated);
  printf("  --- (v2 only fields, off via literal search) ---\n");
  return 0;
}
'''
(H / 'abi_probe.c.in').write_text(probe)
M = pathlib.Path('/home/sx/chenfeng-local/p06a.work/mu/Mu_Basecore')
if not M.is_dir():
    M = pathlib.Path('/home/sx/chenfeng-local/p04diag/mu/Mu_Basecore')
for ver in ('v1', 'v2'):
    src = (H / 'abi_probe.c.in').read_text().replace('#include "HDR"', f'#include "{H / ("UniXNUDiag." + ver + ".h")}"')
    cfile = H / f'abi_probe_{ver}.c'
    cfile.write_text(src)
    exe = O / f'abi_probe_{ver}'
    r = subprocess.run(
        ['gcc', '-O0', '-DMDEPKG_NDEBUG', '-fshort-wchar',
         '-I', str(M / 'MdePkg/Include'), '-I', str(M / 'MdePkg/Include/X64'),
         str(cfile), '-o', str(exe)],
        capture_output=True, text=True)
    print(f'--- {ver} compile rc={r.returncode}')
    if r.returncode == 0:
        out = subprocess.run([str(exe)], capture_output=True, text=True).stdout
        print(out)
        (O / f'abi_{ver}.txt').write_text(out)
    else:
        print(r.stderr[-800:])
