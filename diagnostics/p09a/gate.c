// Host adapter only. The generated includes contain unedited 60801 source.
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "WindowSize.h"
typedef uint8_t UINT8;
typedef uint32_t UINT32;
typedef uint64_t UINT64;
typedef size_t UINTN;
typedef char CHAR8;
typedef int BOOLEAN;
#define TRUE 1
#define FALSE 0
#define CONST const
#define STATIC static
#define MAX_UINTN SIZE_MAX
#define ALIGN_VALUE(n,a) (((n)+(a)-1)&~((UINTN)(a)-1))
#define CompareMem memcmp
#define AsciiStrCmp strcmp
#define ScanMem8(buffer,length,value) memchr((buffer),(value),(length))
#define EFI_COMPROMISED_DATA 33
static UINT32 U32(const void *p) { UINT32 n; memcpy(&n,p,4); return n; }
static UINT64 U64(const void *p) { UINT64 n; memcpy(&n,p,8); return n; }
static int IsZeroBuffer(const UINT8 *p, UINTN n) {
  while (n--) if (*p++) return 0;
  return 1;
}
#include "parser.inc"

static UINT8 tree[1<<24], bundle[1<<24];
static size_t load(const char *path, UINT8 *buf) {
  FILE *f = fopen(path, "rb");
  if (!f) { perror(path); exit(2); }
  size_t n = fread(buf,1,1<<24,f);
  if (fgetc(f)!=EOF || ferror(f) || fclose(f)) exit(2);
  return n;
}

int main(int argc, char **argv) {
  if (argc!=3) return 2;
  UINT8 *Tree=tree, *TrustCaches=bundle;
  UINTN TreeSize=load(argv[1],tree), TrustCacheSize=load(argv[2],bundle);
  UINTN Offset=0, RamdiskOffset=MAX_UINTN, TrustCacheOffset=MAX_UINTN;
  UINTN AddonOffset=MAX_UINTN, PolicyOffset=MAX_UINTN, ExcludedOffset=MAX_UINTN;
  UINTN ExcludedCapacity=0, InputsOffset=MAX_UINTN, CfOffset=MAX_UINTN;
  UINT64 WindowSize=0;
  BOOLEAN KeepPacked=FALSE;
  int Status=0;
  if (!AdtNode(Tree,TreeSize,&Offset,0,3,&RamdiskOffset,&TrustCacheOffset,
               &AddonOffset,&PolicyOffset,&WindowSize,&KeepPacked,&ExcludedOffset,
               &ExcludedCapacity,&InputsOffset,&CfOffset) || Offset!=TreeSize) {
    puts("INVALID_ADT"); return 0;
  }
  // The P07 fixture has no optional addon, policies or XNU ramdisk.
  if (AddonOffset!=MAX_UINTN || PolicyOffset!=MAX_UINTN ||
      RamdiskOffset!=MAX_UINTN || KeepPacked) return 3;
#include "pair.inc"
  puts("ACCEPT");
  return 0;
Fail:
  if (Status!=EFI_COMPROMISED_DATA) return 4;
  if (TrustCacheOffset==MAX_UINTN) puts("NO_SLOT");
  else if (!IsZeroBuffer(Tree+TrustCacheOffset,16)) puts("NONZERO_SLOT");
  else puts("INVALID_BUNDLE");
  return 0;
}
