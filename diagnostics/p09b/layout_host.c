// SPDX-License-Identifier: BSD-2-Clause-Patent
// Host adapter for the P0-9B.1 offline layout check. layout.inc is generated from the 60801
// DarwinBoot.c / MemoryWindow.h by layout_check.py; the parsing (ParseKernel, AdtNode) and
// PlaceImage are the unedited 60801 functions. No hardware access, no firmware calls.
#include <errno.h>
#include <stdint.h>
#include <stddef.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "WindowSize.h"

typedef uint8_t UINT8;
typedef uint16_t UINT16;
typedef uint32_t UINT32;
typedef uint64_t UINT64;
typedef size_t UINTN;
typedef char CHAR8;
typedef int BOOLEAN;
typedef int EFI_STATUS;
#define TRUE 1
#define FALSE 0
#define STATIC static
#define VOID void
#define CONST const
#define MAX_UINT64 UINT64_MAX
#define MAX_UINTN SIZE_MAX
#define EFI_SUCCESS 0
#define EFI_LOAD_ERROR 1
#define EFI_UNSUPPORTED 2
#define EFI_COMPROMISED_DATA 3
#define EFI_ERROR(s) ((s) != 0)
#define MIN(a, b) (((a) < (b)) ? (a) : (b))
#define MAX(a, b) (((a) > (b)) ? (a) : (b))
#define ALIGN_VALUE(v, a) (((v) + ((a) - 1)) & ~((UINTN)(a) - 1))
#define EFI_PAGE_SIZE 4096ULL
#define EFI_PAGE_MASK 4095ULL
#define SIZE_2MB (2ULL << 20)
#define SIZE_16KB 16384ULL
#define SIZE_16MB (16ULL << 20)
#define SIZE_256MB (256ULL << 20)
#define CompareMem memcmp
#define AsciiStrCmp strcmp
#define ScanMem8(buffer, length, value) memchr((buffer), (value), (length))
#define ZeroMem(buffer, length) memset((buffer), 0, (length))

static UINT32 ReadUnaligned32(const UINT32 *p) { UINT32 n; memcpy(&n, p, 4); return n; }
static UINT64 ReadUnaligned64(const UINT64 *p) { UINT64 n; memcpy(&n, p, 8); return n; }
static int IsZeroBuffer(const UINT8 *p, UINTN n) { while (n--) if (*p++) return 0; return 1; }

#include "layout.inc"

static int parse_u64(const char *text, UINT64 *out)
{
  char *end = NULL;
  errno = 0;
  unsigned long long value = strtoull(text, &end, 0);
  if (errno || end == text || *end != '\0') return 0;
  *out = (UINT64)value;
  return 1;
}

static int read_file(const char *path, UINT8 **data, size_t *size)
{
  FILE *f = fopen(path, "rb");
  if (!f) return 0;
  if (fseek(f, 0, SEEK_END) != 0) { fclose(f); return 0; }
  long length = ftell(f);
  if (length <= 0 || fseek(f, 0, SEEK_SET) != 0) { fclose(f); return 0; }
  UINT8 *buffer = malloc((size_t)length);
  if (!buffer || fread(buffer, 1, (size_t)length, f) != (size_t)length) { free(buffer); fclose(f); return 0; }
  fclose(f);
  *data = buffer;
  *size = (size_t)length;
  return 1;
}

static int add_overflow(UINT64 a, UINT64 b, UINT64 *out)
{
  if (a > UINT64_MAX - b) return 1;
  *out = a + b;
  return 0;
}

static int align_overflow(UINT64 value, UINT64 alignment, UINT64 *out)
{
  UINT64 sum;
  if (add_overflow(value, alignment - 1, &sum)) return 1;
  *out = sum & ~(alignment - 1);
  return 0;
}

static void reject(const char *reason)
{
  printf("status=rejected\n");
  printf("reason=%s\n", reason);
}

int main(int argc, char **argv)
{
  if (argc != 8) {
    fprintf(stderr, "usage: %s <kernel.macho> <kernel.macho.adt> <descriptor_start> <ramdisk_bytes> <trustcache_bytes> <addon_bytes> <policy_bytes>\n", argv[0]);
    return 2;
  }
  UINT64 descriptorStart, ramdiskBytes, trustCacheBytes, addonBytes, policyBytes;
  if (!parse_u64(argv[3], &descriptorStart) || !parse_u64(argv[4], &ramdiskBytes) ||
      !parse_u64(argv[5], &trustCacheBytes) || !parse_u64(argv[6], &addonBytes) ||
      !parse_u64(argv[7], &policyBytes)) {
    fprintf(stderr, "invalid numeric argument\n");
    return 2;
  }
  UINT8 *kernel = NULL, *adt = NULL;
  size_t kernelSize = 0, adtSize = 0;
  if (!read_file(argv[1], &kernel, &kernelSize) || !read_file(argv[2], &adt, &adtSize)) {
    fprintf(stderr, "cannot read input files\n");
    return 2;
  }
  if (kernelSize > SIZE_256MB || adtSize > SIZE_16MB) {
    fprintf(stderr, "input exceeds loader limits\n");
    free(kernel); free(adt);
    return 2;
  }

  KERNEL parsedKernel;
  EFI_STATUS status = ParseKernel(kernel, kernelSize, &parsedKernel);
  if (EFI_ERROR(status)) {
    reject("kernel_parse");
    free(kernel); free(adt);
    return 0;
  }

  UINTN offset = 0, ramdiskOffset = MAX_UINTN, trustCacheOffset = MAX_UINTN;
  UINTN addonOffset = MAX_UINTN, policyOffset = MAX_UINTN, excludedOffset = MAX_UINTN;
  UINTN excludedCapacity = 0, inputsOffset = MAX_UINTN, cfOffset = MAX_UINTN;
  UINT64 windowSize = 0;
  BOOLEAN keepPacked = FALSE;
  BOOLEAN adtOk = AdtNode(adt, adtSize, &offset, 0, 3, &ramdiskOffset, &trustCacheOffset,
                          &addonOffset, &policyOffset, &windowSize, &keepPacked,
                          &excludedOffset, &excludedCapacity, &inputsOffset, &cfOffset);
  if (!adtOk || offset != adtSize) {
    reject("adt_parse");
    free(kernel); free(adt);
    return 0;
  }

  const int explicitWindow = windowSize != 0;
  if (windowSize == 0) windowSize = WINDOW_SIZE;
  const int excluded = excludedOffset != MAX_UINTN;

  UINT64 alignedStart, address;
  const UINT64 blockOffset = parsedKernel.Base & (BLOCK_SIZE - 1);
  if (align_overflow(descriptorStart, BLOCK_SIZE, &alignedStart) || alignedStart < descriptorStart ||
      add_overflow(alignedStart, blockOffset, &address)) {
    reject("overflow");
    free(kernel); free(adt);
    return 0;
  }

  // PlaceImage performs UINT64 arithmetic without overflow checks; recompute with checked
  // arithmetic afterwards and reject any wrapped or inconsistent result.
  LAYOUT layout;
  PlaceImage(address, &parsedKernel, adtSize, (UINTN)ramdiskBytes, (UINTN)trustCacheBytes,
             (UINTN)addonBytes, (UINTN)policyBytes, &layout);

  UINT64 span, value, args, tree, ramdisk, trustcache, addon, policy, end;
  int overflow = 0;
  if (parsedKernel.End < parsedKernel.Base) overflow = 1;
  span = parsedKernel.End - parsedKernel.Base;
  if (!overflow && (add_overflow(address, span, &value) || align_overflow(value, SIZE_16KB, &args) ||
      add_overflow(args, EFI_PAGE_SIZE, &tree) || add_overflow(tree, adtSize, &value) ||
      align_overflow(value, EFI_PAGE_SIZE, &ramdisk) || add_overflow(ramdisk, ramdiskBytes, &trustcache) ||
      add_overflow(trustcache, trustCacheBytes, &value) || align_overflow(value, SIZE_16KB, &addon) ||
      add_overflow(addon, addonBytes, &value) || align_overflow(value, SIZE_16KB, &policy) ||
      add_overflow(policy, policyBytes, &value) || align_overflow(value, SIZE_16KB, &end) ||
      end < address)) {
    overflow = 1;
  }
  if (!overflow && (layout.Args != args || layout.Tree != tree || layout.Ramdisk != ramdisk ||
      layout.TrustCache != trustcache || layout.Addon != addon || layout.Policy != policy ||
      layout.Used != end - address)) {
    overflow = 1;
  }
  if (overflow) {
    reject("overflow");
    free(kernel); free(adt);
    return 0;
  }
  if (windowSize < BLOCK_SIZE || layout.Used > windowSize - BLOCK_SIZE) {
    reject("used_exceeds_window");
    free(kernel); free(adt);
    return 0;
  }
  if (add_overflow(address, windowSize, &value)) {
    reject("overflow");
    free(kernel); free(adt);
    return 0;
  }
  const UINT64 windowEnd = value;
  UINT64 headSize = 0;
  if (excluded) {
    const UINT64 reserve = DARWIN_WINDOW_RESERVE(windowSize);
    if (add_overflow(layout.Used, reserve, &value) || align_overflow(value, EFI_PAGE_SIZE, &headSize) ||
        headSize > windowSize) {
      reject("head_exceeds_window");
      free(kernel); free(adt);
      return 0;
    }
  }

  printf("status=ok\n");
  printf("explicit_window=%d\n", explicitWindow);
  printf("excluded=%d\n", excluded);
  printf("keep_packed=%d\n", keepPacked ? 1 : 0);
  printf("has_ramdisk=%d\n", ramdiskOffset != MAX_UINTN);
  printf("has_trustcache=%d\n", trustCacheOffset != MAX_UINTN);
  printf("has_addon=%d\n", addonOffset != MAX_UINTN);
  printf("has_policy=%d\n", policyOffset != MAX_UINTN);
  printf("kernel_base=0x%llx\n", (unsigned long long)parsedKernel.Base);
  printf("kernel_end=0x%llx\n", (unsigned long long)parsedKernel.End);
  printf("kernel_entry=0x%llx\n", (unsigned long long)parsedKernel.Entry);
  printf("segments=%llu\n", (unsigned long long)parsedKernel.Count);
  printf("window_size=0x%llx\n", (unsigned long long)windowSize);
  printf("window_end=0x%llx\n", (unsigned long long)windowEnd);
  printf("descriptor_aligned_start=0x%llx\n", (unsigned long long)alignedStart);
  printf("block_offset=0x%llx\n", (unsigned long long)blockOffset);
  printf("address=0x%llx\n", (unsigned long long)address);
  printf("args=0x%llx\n", (unsigned long long)layout.Args);
  printf("tree=0x%llx\n", (unsigned long long)layout.Tree);
  printf("ramdisk=0x%llx\n", (unsigned long long)layout.Ramdisk);
  printf("trustcache=0x%llx\n", (unsigned long long)layout.TrustCache);
  printf("addon=0x%llx\n", (unsigned long long)layout.Addon);
  printf("policy=0x%llx\n", (unsigned long long)layout.Policy);
  printf("used=0x%llx\n", (unsigned long long)layout.Used);
  printf("head_size=0x%llx\n", (unsigned long long)headSize);
  printf("top_of_kernel_data=0x%llx\n", (unsigned long long)(address + layout.Used));
  free(kernel); free(adt);
  return 0;
}
