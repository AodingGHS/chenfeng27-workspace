// SPDX-License-Identifier: BSD-2-Clause-Patent
// Snapshot only. No MMIO, allocation, page reservation or boot-service calls.
#define CF_MAP_BYTES (16 + 512 * 24)
STATIC VOID
ChenfengSnapshot (UINT8 *Out, CONST VOID *Map, UINTN Size, UINTN Stride)
{
  UINTN I;
  UINT32 Count = 0;
  ZeroMem (Out, CF_MAP_BYTES);
  if (!Map || Stride < sizeof (EFI_MEMORY_DESCRIPTOR) || Size % Stride != 0) { return; }
  for (I = 0; I < Size; I += Stride) {
    EFI_MEMORY_DESCRIPTOR D;
    UINT8 *Row;
    CopyMem (&D, (CONST UINT8 *)Map + I, sizeof (D));
    if (D.PhysicalStart >= 0x100000000ULL || !D.NumberOfPages) { continue; }
    if (Count >= 512 || (D.PhysicalStart & 4095) ||
        D.NumberOfPages > (MAX_UINT64 - D.PhysicalStart) / 4096) { return; }
    Row = Out + 16 + Count * 24;
    WriteUnaligned64 ((UINT64 *)Row, D.PhysicalStart);
    WriteUnaligned64 ((UINT64 *)(Row + 8), D.NumberOfPages * 4096);
    WriteUnaligned32 ((UINT32 *)(Row + 16), D.Type);
    ++Count;
  }
  if (!Count) { return; }
  WriteUnaligned32 ((UINT32 *)(Out + 4), 1);
  WriteUnaligned32 ((UINT32 *)(Out + 8), Count);
  WriteUnaligned32 ((UINT32 *)(Out + 12), 24);
  CopyMem (Out, "CFUM", 4);
}
