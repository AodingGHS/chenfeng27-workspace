
#include <stdio.h>
#include <stddef.h>
#include <Uefi.h>
#include "/mnt/e/新建文件夹 (2)/build-logs/p0-6a/headers/UniXNUDiag.v1.h"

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
