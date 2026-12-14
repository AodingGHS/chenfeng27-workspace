/* P0-4 host test for UniXNUDiagFormat: covers every stage / branch / failure. */
#include <stdio.h>
#include <string.h>
#include <Uefi.h>
#include "UniXNUDiag.h"

static int gFail = 0;

static void fill (UNIXNU_DIAG_TRACE *t)
{
  memset (t, 0, sizeof (*t));
  t->Signature = UNIXNU_DIAG_SIGNATURE;
  t->Revision = UNIXNU_DIAG_REVISION;
  t->BuildId = 20261214;
  t->TracePresent = 1;
}

static int has (CHAR16 lines[][UNIXNU_DIAG_LINE_MAX], const char *needle)
{
  for (int i = 0; i < UNIXNU_DIAG_LINES; i++) {
    char ascii[UNIXNU_DIAG_LINE_MAX];
    int j = 0;
    for (; lines[i][j] != 0 && j < UNIXNU_DIAG_LINE_MAX - 1; j++) ascii[j] = (char)lines[i][j];
    ascii[j] = 0;
    if (strstr (ascii, needle)) return 1;
  }
  return 0;
}

static void expect (const char *scenario, UNIXNU_DIAG_TRACE *t, const char *needle, int want)
{
  CHAR16 lines[UNIXNU_DIAG_LINES][UNIXNU_DIAG_LINE_MAX];
  UINTN n = UniXNUDiagFormat (t, lines);
  int found = has (lines, needle);
  int ok = (found == want);
  printf ("  [%s] %-38s %-24s n=%u\n", ok ? "OK  " : "FAIL", scenario, needle, (unsigned)n);
  if (!ok) gFail++;
}

static void dump (const char *name, UNIXNU_DIAG_TRACE *t)
{
  CHAR16 lines[UNIXNU_DIAG_LINES][UNIXNU_DIAG_LINE_MAX];
  UINTN n = UniXNUDiagFormat (t, lines);
  printf ("\n===== %s =====\n", name);
  for (UINTN i = 0; i < n; i++) {
    for (int j = 0; lines[i][j]; j++) putchar ((char)lines[i][j]);
    putchar ('\n');
  }
}

int main (void)
{
  UNIXNU_DIAG_TRACE t;

  printf ("P0-4 formatter host test\n");
  /* 0: no trace */
  expect ("no trace", NULL, "NO TRACE", 1);
  expect ("no trace (no PACKED)", NULL, "FORMAT", 0);

  /* 1: trace with nothing run */
  fill (&t);
  expect ("not run", &t, "ENTRY HOB   -", 1);

  /* 2: HOB missing */
  fill (&t); t.HobState = UniXNUStateFail;
  expect ("hob missing", &t, "ENTRY HOB   FAIL", 1);

  /* 3: initrd missing */
  fill (&t); t.HobState = UniXNUStateOk; t.HobX0 = 0xB57C1000ULL; t.HobBytes = 8;
  t.FdtState = UniXNUStateOk; t.FdtAddr = 0xB57C1000ULL; t.FdtSize = 0x4404; t.FdtHeaderOk = 1;
  t.ChosenState = UniXNUStateOk; t.ChosenOffset = 664;
  t.InitrdState = UniXNUStateFail;
  expect ("initrd missing", &t, "INITRD      FAIL", 1);

  /* 4: raw success */
  fill (&t);
  t.HobState = UniXNUStateOk; t.HobX0 = 0xB57C1000ULL; t.HobBytes = 8;
  t.FdtState = UniXNUStateOk; t.FdtAddr = 0xB57C1000ULL; t.FdtSize = 0x4404; t.FdtHeaderOk = 1;
  t.ChosenState = UniXNUStateOk; t.ChosenOffset = 664;
  t.InitrdState = UniXNUStateOk; t.InitrdStart = 0xB59C2000ULL; t.InitrdEnd = 0xB69C2000ULL; t.InitrdBytes = 0x1000000;
  t.HeadState = UniXNUStateOk; t.Head[0] = 0xEB; t.Head[1] = 0x3C; t.Head[2] = 0x90; t.Head[3] = 0x4D;
  t.FormatState = UniXNUStateOk; t.FormatKind = UniXNUFormatRaw; t.GeometryState = UniXNUStateSkipped;
  t.BlockIoState = UniXNUStateOk; t.LastBlock = 0x7FFF;
  expect ("raw success: decompress skipped", &t, "DECOMPRESS  SKIP raw", 1);
  expect ("raw success: format", &t, "FORMAT      OK RAW", 1);

  /* 5: packed, locate fails */
  fill (&t);
  t.HobState = UniXNUStateOk;
  t.InitrdState = UniXNUStateOk; t.HeadState = UniXNUStateOk; t.Head[0] = 'U'; t.Head[1] = 'N';
  t.FormatState = UniXNUStateOk; t.FormatKind = UniXNUFormatPacked; t.LogicalBytes = 94286848ULL;
  t.ChunkCount = 90; t.GeometryState = UniXNUStateOk;
  t.LocateState = UniXNUStateFail; t.LocateStatus = 0x800000000000000EULL;
  expect ("locate fail", &t, "DECOMPRESS  FAIL loc=", 1);

  /* 6: cache alloc fails */
  fill (&t); t.FormatKind = UniXNUFormatPacked; t.LocateState = UniXNUStateOk;
  t.CacheState = UniXNUStateFail; t.CacheStatus = 0x8000000000000009ULL;
  expect ("cache fail", &t, "ALLOC CACHE FAIL", 1);

  /* 7: GetInfo fails on chunk 0 */
  fill (&t); t.FormatKind = UniXNUFormatPacked; t.LocateState = UniXNUStateOk; t.CacheState = UniXNUStateOk;
  t.GetInfoState = UniXNUStateFail; t.GetInfoExpected = 1048576; t.GetInfoActual = 0;
  expect ("getinfo chunk 0 fail", &t, "CHUNK 0     FAIL", 1);

  /* 8: first chunk decompress fails */
  fill (&t); t.FormatKind = UniXNUFormatPacked; t.LocateState = UniXNUStateOk; t.CacheState = UniXNUStateOk;
  t.GetInfoState = UniXNUStateOk; t.GetInfoExpected = 1048576; t.GetInfoActual = 1048576;
  t.DecompressState = UniXNUStateFail; t.FirstFailChunk = 0; t.FirstFailStatus = 1;
  expect ("chunk 0 decompress fail", &t, "dec=FAIL", 1);

  /* 9: later chunk fails -> first fail chunk reported */
  fill (&t); t.FormatKind = UniXNUFormatPacked; t.LocateState = UniXNUStateOk; t.CacheState = UniXNUStateOk;
  t.GetInfoState = UniXNUStateOk; t.DecompressState = UniXNUStateOk;
  t.BlockIoState = UniXNUStateFail; t.FirstFailStage = 7; t.FirstFailId = 41; t.FirstFailCode = 2;
  expect ("later chunk fail: first error", &t, "FIRST ERROR stage=7 id=41 st=2", 1);

  /* 10: BlockIO ok but no volume */
  fill (&t); t.FormatKind = UniXNUFormatRaw; t.BlockIoState = UniXNUStateOk; t.LastBlock = 0x7FFF;
  t.VolumeState = UniXNUStateFail; t.VolumesSeen = 2; t.ReadState = UniXNUStateFail; t.ReadStatus = 0x800000000000000EULL;
  expect ("blockio ok no volume", &t, "FILESYSTEM  FAIL", 1);

  /* 11: no config file */
  fill (&t); t.FormatKind = UniXNUFormatRaw; t.BlockIoState = UniXNUStateOk;
  t.VolumeState = UniXNUStateOk; t.ReadState = UniXNUStateFail; t.ReadStatus = 0x800000000000000EULL;
  expect ("no config file", &t, "CONFIG OPEN FAIL", 1);

  /* 12: TOML parse fail */
  fill (&t); t.FormatKind = UniXNUFormatRaw; t.BlockIoState = UniXNUStateOk;
  t.VolumeState = UniXNUStateOk; t.ReadState = UniXNUStateOk; t.ReadBytes = 469;
  t.TomlState = UniXNUStateFail; t.TomlStatus = 3; t.TomlLine = 7;
  expect ("toml parse fail", &t, "TOML PARSE  FAIL", 1);

  /* 13: multi-volume fail then success */
  fill (&t); t.FormatKind = UniXNUFormatRaw; t.BlockIoState = UniXNUStateOk;
  t.VolumeState = UniXNUStateOk; t.VolumesSeen = 3; t.BootVolumeSeen = 1;
  t.ReadState = UniXNUStateOk; t.ReadBytes = 469; t.TomlState = UniXNUStateOk;
  t.SourceKind = UniXNUConfigSourceExternal; t.ApplyState = UniXNUStateOk; t.EntryCount = 1;
  expect ("fail-then-success: external", &t, "CONFIG SRC  external apply=OK ent=1", 1);

  /* 14: full success */
  fill (&t);
  t.HobState = UniXNUStateOk; t.HobX0 = 0xB57C1000ULL; t.HobBytes = 8;
  t.FdtState = UniXNUStateOk; t.FdtAddr = 0xB57C1000ULL; t.FdtSize = 0x4404; t.FdtHeaderOk = 1;
  t.ChosenState = UniXNUStateOk; t.ChosenOffset = 664;
  t.InitrdState = UniXNUStateOk; t.InitrdStart = 0xB59C2000ULL; t.InitrdEnd = 0xB7577BC0ULL;
  t.InitrdBytes = 29060032ULL;
  t.HeadState = UniXNUStateOk; t.Head[0] = 'U'; t.Head[1] = 'N'; t.Head[2] = 'X'; t.Head[3] = 'N';
  t.Head[4] = 'F'; t.Head[5] = 'A'; t.Head[6] = 'T'; t.Head[7] = '1';
  t.FormatState = UniXNUStateOk; t.FormatKind = UniXNUFormatPacked; t.LogicalBytes = 94286848ULL;
  t.ChunkBytes = 1048576; t.ChunkCount = 90; t.GeometryState = UniXNUStateOk;
  t.LocateState = UniXNUStateOk; t.LocateStatus = 0;
  t.CacheState = UniXNUStateOk; t.CacheStatus = 0;
  t.GetInfoState = UniXNUStateOk; t.GetInfoStatus = 0; t.GetInfoExpected = 1048576; t.GetInfoActual = 1048576;
  t.ScratchState = UniXNUStateOk; t.ScratchBytes = 0x10000;
  t.DecompressState = UniXNUStateOk;
  t.BlockIoState = UniXNUStateOk; t.LastBlock = 94286848ULL/512 - 1;
  t.VolumeState = UniXNUStateOk; t.VolumesSeen = 1; t.BootVolumeSeen = 1;
  t.ReadState = UniXNUStateOk; t.ReadBytes = 469; t.TomlState = UniXNUStateOk;
  t.SourceKind = UniXNUConfigSourceExternal; t.ApplyState = UniXNUStateOk; t.EntryCount = 1;
  expect ("full success: entry", &t, "ENTRY HOB   OK", 1);
  expect ("full success: format", &t, "FORMAT      OK PACKED", 1);
  expect ("full success: blockio", &t, "BLOCK IO    OK", 1);
  expect ("full success: no error", &t, "FIRST ERROR none", 1);
  expect ("full success: end", &t, "P0-4 END", 1);

  dump ("full success sample", &t);

  printf ("\nRESULT: %s (%d failures)\n", gFail ? "FAIL" : "PASS", gFail);
  return gFail ? 1 : 0;
}
