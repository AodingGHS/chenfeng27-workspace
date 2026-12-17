/*
 * P0-3 host replay: decompress the UNXNFAT1 vendor ramdisk with the SAME UEFI
 * decompress implementation the firmware links (MdePkg/Library/BaseUefiDecompressLib).
 *
 * The library is compiled in below via the build script; this file provides the
 * tiny BaseMemoryLib glue it needs and the UNXNFAT1 chunk table walk that mirrors
 * UniXNURamDiskDxe.c's PublishInitrd / ReadPackedChunk.
 */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdint.h>

#include <Base.h>
#include <Library/UefiDecompressLib.h>

/* BaseMemoryLib / BaseLib glue (the library uses SetMem, SetMem16, LShiftU64, ReadUnaligned32). */
VOID *
SetMem (
  IN VOID   *Buffer,
  IN UINTN  Length,
  IN UINT8  Value
  )
{
  memset (Buffer, Value, (size_t)Length);
  return Buffer;
}

VOID *
SetMem16 (
  IN VOID   *Buffer,
  IN UINTN  Length,
  IN UINT16 Value
  )
{
  UINT16 *p = (UINT16 *)Buffer;
  for (UINTN i = 0; i < Length / 2; i++) {
    p[i] = Value;
  }
  return Buffer;
}

UINT64
LShiftU64 (
  IN UINT64  Operand,
  IN UINTN   Count
  )
{
  return Operand << Count;
}

UINT32
ReadUnaligned32 (
  IN CONST UINT32  *Buffer
  )
{
  return *(volatile CONST UINT32 *)Buffer;
}

#define PACKED_HEADER_SIZE  24
#define PACKED_CHUNK_SIZE   (1024u * 1024u)

static uint32_t rd32 (const unsigned char *p)
{
  return (uint32_t)p[0] | ((uint32_t)p[1] << 8) | ((uint32_t)p[2] << 16) | ((uint32_t)p[3] << 24);
}

static uint64_t rd64 (const unsigned char *p)
{
  return (uint64_t)rd32 (p) | ((uint64_t)rd32 (p + 4) << 32);
}

int
main (int argc, char **argv)
{
  if (argc < 3) {
    fprintf (stderr, "usage: %s <packed.ramdisk> <out.fat> [reference.fat]\n", argv[0]);
    return 2;
  }

  const char *packed_path = argv[1];
  const char *out_path    = argv[2];
  const char *ref_path    = (argc > 3) ? argv[3] : NULL;

  FILE *f = fopen (packed_path, "rb");
  if (!f) { perror (packed_path); return 2; }
  fseek (f, 0, SEEK_END);
  long packed_len = ftell (f);
  fseek (f, 0, SEEK_SET);
  if (packed_len < 0) { fprintf (stderr, "cannot size %s\n", packed_path); fclose (f); return 2; }
  unsigned char *packed = malloc (packed_len ? (size_t)packed_len : 1);
  if (!packed || fread (packed, 1, (size_t)packed_len, f) != (size_t)packed_len) { perror ("read packed"); return 2; }
  fclose (f);

  if (packed_len < PACKED_HEADER_SIZE || memcmp (packed, "UNXNFAT1", 8) != 0) {
    fprintf (stderr, "not UNXNFAT1\n");
    return 2;
  }
  uint64_t logical = rd64 (packed + 8);
  uint32_t chunk   = rd32 (packed + 16);
  uint32_t count   = rd32 (packed + 20);
  printf ("packed=%ld magic=UNXNFAT1 logical=%llu chunk=%u count=%u\n",
          packed_len, (unsigned long long)logical, chunk, count);
  if (chunk != PACKED_CHUNK_SIZE || logical == 0 || logical > (1ULL << 34) ||
      count != (uint32_t)((logical - 1) / chunk + 1)) {
    fprintf (stderr, "invalid packed geometry\n");
    return 2;
  }
  if ((uint64_t)PACKED_HEADER_SIZE + (uint64_t)count * 8 > (uint64_t)packed_len) {
    fprintf (stderr, "chunk table exceeds source\n");
    return 2;
  }

  unsigned char *out = malloc ((size_t)logical);
  if (!out) { fprintf (stderr, "out of memory for %llu bytes\n", (unsigned long long)logical); free (packed); return 2; }
  unsigned char *ref = NULL;
  if (ref_path) {
    FILE *r = fopen (ref_path, "rb");
    if (!r) { perror (ref_path); return 2; }
    fseek (r, 0, SEEK_END);
    long ref_len = ftell (r);
    fseek (r, 0, SEEK_SET);
    if ((uint64_t)ref_len != logical) {
      fprintf (stderr, "reference length %ld != logical %llu\n", ref_len, (unsigned long long)logical);
      return 2;
    }
    ref = malloc ((size_t)ref_len);
    if (!ref || fread (ref, 1, (size_t)ref_len, r) != (size_t)ref_len) { perror ("read ref"); return 2; }
    fclose (r);
  }

  int failures = 0;
  for (uint32_t i = 0; i < count; i++) {
    uint32_t offset = rd32 (packed + PACKED_HEADER_SIZE + i * 8);
    uint32_t length = rd32 (packed + PACKED_HEADER_SIZE + i * 8 + 4);
    uint32_t expect = (uint32_t)((logical - (uint64_t)i * chunk) < chunk ? (logical - (uint64_t)i * chunk) : chunk);
    const unsigned char *src = packed + offset;
    unsigned char *dst = out + (uint64_t)i * chunk;

    printf ("chunk %02u offset=%-8u length=%-7u expect=%u ", i, offset, length, expect);
    if (offset < PACKED_HEADER_SIZE + count * 8 || length < 8 || (uint64_t)offset + length > (uint64_t)packed_len) {
      printf ("GEOMETRY-FAIL\n");
      failures++;
      continue;
    }

    UINT32 dst_size = 0, scratch_size = 0;
    RETURN_STATUS st = UefiDecompressGetInfo (src, length, &dst_size, &scratch_size);
    if (st != RETURN_SUCCESS || dst_size != expect) {
      printf ("GETINFO-FAIL status=%llu dst=%u scratch=%u\n",
              (unsigned long long)st, dst_size, scratch_size);
      failures++;
      continue;
    }

    void *scratch = malloc (scratch_size ? scratch_size : 1);
    st = UefiDecompress (src, dst, scratch);
    free (scratch);
    if (st != RETURN_SUCCESS) {
      printf ("DECOMPRESS-FAIL status=%llu\n", (unsigned long long)st);
      failures++;
      continue;
    }

    if (ref) {
      if (memcmp (dst, ref + (uint64_t)i * chunk, expect) != 0) {
        printf ("MISMATCH\n");
        failures++;
        continue;
      }
      printf ("OK (matched reference)\n");
    } else {
      printf ("OK\n");
    }
  }

  FILE *o = fopen (out_path, "wb");
  if (!o) { perror (out_path); free (out); free (ref); free (packed); return 2; }
  if (fwrite (out, 1, (size_t)logical, o) != (size_t)logical || fclose (o) != 0) {
    fprintf (stderr, "short write to %s\n", out_path);
    free (out); free (ref); free (packed);
    return 2;
  }
  free (out);
  free (ref);
  free (packed);
  printf ("chunks=%u failures=%d output=%s bytes=%llu\n",
          count, failures, out_path, (unsigned long long)logical);
  return failures ? 1 : 0;
}
