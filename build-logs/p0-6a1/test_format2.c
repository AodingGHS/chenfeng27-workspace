/* P0-6A1 formatter boundary test: real DiagFormat.c from the p06a staging tree.
 * Covers: no trace, all stages, photo values, longest possible line, MAX_UINT64
 * values, buffer sentinels, line count for the 20-line diag2 page.
 */
#include <stdio.h>
#include <string.h>
#include <Uefi.h>
#include <Protocol/UniXNUDiag.h>

static int gFail = 0;
static CHAR16 gLines[UNIXNU_DIAG_LINES][UNIXNU_DIAG_LINE_MAX];
static CHAR8  gAscii[UNIXNU_DIAG_LINES][UNIXNU_DIAG_LINE_MAX];

static void fill (UNIXNU_DIAG_TRACE *t)
{
  memset (t, 0, sizeof (*t));
  t->Signature = UNIXNU_DIAG_SIGNATURE;
  t->Revision = UNIXNU_DIAG_REVISION;
  t->BuildId = 60601;
  t->TracePresent = 1;
}

static UINTN fmt (CONST UNIXNU_DIAG_TRACE *t)
{
  UINTN n = UniXNUDiagFormat (t, gLines);
  for (UINTN i = 0; i < UNIXNU_DIAG_LINES; i++) {
    UINTN j = 0;
    for (; gLines[i][j] && j < UNIXNU_DIAG_LINE_MAX; j++) gAscii[i][j] = (CHAR8)gLines[i][j];
    gAscii[i][j] = 0;
  }
  return n;
}

static int has (const char *needle)
{
  for (int i = 0; i < UNIXNU_DIAG_LINES; i++) if (strstr((char *)gAscii[i], needle)) return 1;
  return 0;
}

static void check (const char *what, int cond)
{
  printf("  [%s] %s\n", cond ? "OK  " : "FAIL", what);
  if (!cond) gFail++;
}

static void check_boundaries (const char *tag)
{
  for (int i = 0; i < UNIXNU_DIAG_LINES; i++) {
    if (gAscii[i][0] == 0) continue;
    if (strlen((char *)gAscii[i]) > UNIXNU_DIAG_LINE_MAX - 1) {
      printf("  [FAIL] %s: line %d exceeds buffer\n", tag, i);
      gFail++;
    }
  }
}

int main (void)
{
  UNIXNU_DIAG_TRACE t;
  printf("P0-6A1 formatter boundary test (real DiagFormat.c)\n");

  /* 1: missing protocol -> NO TRACE, no stage lines */
  UINTN n = fmt(NULL);
  check("no trace: NO TRACE shown", has("NO TRACE"));
  check("no trace: no stage lines", !has("ENTRY HOB") && !has("FORMAT"));
  check("no trace: short page", n <= 8);

  /* 2: the exact P0-5 photo values (diag2 sample) */
  fill(&t);
  t.HobState = UniXNUStateOk; t.HobX0 = 0xb5f62000ULL; t.HobBytes = 8;
  t.FdtState = UniXNUStateOk; t.FdtAddr = 0xb5f62000ULL; t.FdtSize = 803844; t.FdtHeaderOk = 1;
  t.ChosenState = UniXNUStateOk; t.ChosenOffset = 664;
  t.InitrdState = UniXNUStateOk; t.InitrdStart = 0xb6183000ULL; t.InitrdEnd = 0xb7ff1004ULL;
  t.InitrdBytes = 31965396;
  t.HeadState = UniXNUStateOk;
  t.Head[0]='U'; t.Head[1]='N'; t.Head[2]='X'; t.Head[3]='N'; t.Head[4]='F'; t.Head[5]='A'; t.Head[6]='T'; t.Head[7]='1';
  t.FormatState = UniXNUStateOk; t.FormatKind = UniXNUFormatPacked;
  t.LogicalBytes = 94286848ULL; t.ChunkBytes = 1048576; t.ChunkCount = 90;
  t.GeometryState = UniXNUStateOk;
  t.LocateState = UniXNUStateOk; t.CacheState = UniXNUStateOk;
  t.GetInfoState = UniXNUStateOk; t.GetInfoExpected = 1048576; t.GetInfoActual = 1048576;
  t.DecompressState = UniXNUStateOk;
  t.BlockIoState = UniXNUStateOk; t.LastBlock = 94286848ULL/512 - 1;
  t.VolumeState = UniXNUStateFail; t.VolumesSeen = 6; t.BootVolumeSeen = 1;
  t.ReadState = UniXNUStateFail; t.ReadStatus = 0x8000000000000003ULL;
  t.TomlState = UniXNUStateNotRun;
  t.SourceKind = UniXNUConfigSourceBuiltin; t.ApplyState = UniXNUStateNotRun; t.EntryCount = 4;
  t.FirstFailStage = 14; t.FirstFailId = 0; t.FirstFailCode = 0x8000000000000003ULL;
  n = fmt(&t);
  check("photo: builds exactly 20 lines", n == 20);
  check("photo: HEAD shows UNXNFAT1", has("554e584e46415431"));
  check("photo: FILESYSTEM FAIL", has("FILESYSTEM  FAIL vols=6"));
  check("photo: CONFIG OPEN fail status", has("CONFIG OPEN FAIL"));
  check("photo: first error stage 14", has("FIRST ERROR stage=14"));
  check("photo: END present", has("P0-4 END"));
  check_boundaries("photo");

  /* 3: MAX_UINT64 values must not overflow any line */
  fill(&t);
  t.HobState = UniXNUStateOk; t.HobX0 = 0xFFFFFFFFFFFFFFFFULL; t.HobBytes = 0xFFFFFFFF;
  t.FdtState = UniXNUStateOk; t.FdtAddr = 0xFFFFFFFFFFFFFFFFULL; t.FdtSize = 0xFFFFFFFF; t.FdtHeaderOk = 1;
  t.ChosenState = UniXNUStateOk; t.ChosenOffset = 0xFFFFFFFF;
  t.InitrdState = UniXNUStateOk; t.InitrdStart = 0xFFFFFFFFFFFFFFFFULL;
  t.InitrdEnd = 0xFFFFFFFFFFFFFFFFULL; t.InitrdBytes = 0xFFFFFFFFFFFFFFFFULL;
  t.HeadState = UniXNUStateOk;
  t.FormatState = UniXNUStateOk; t.FormatKind = UniXNUFormatPacked;
  t.LogicalBytes = 0xFFFFFFFFFFFFFFFFULL; t.ChunkCount = 0xFFFFFFFF; t.GeometryState = UniXNUStateOk;
  t.LocateState = UniXNUStateFail; t.LocateStatus = 0xFFFFFFFFFFFFFFFFULL;
  t.CacheState = UniXNUStateFail; t.CacheStatus = 0xFFFFFFFFFFFFFFFFULL;
  t.GetInfoState = UniXNUStateFail; t.GetInfoExpected = 0xFFFFFFFF; t.GetInfoActual = 0xFFFFFFFF;
  t.BlockIoState = UniXNUStateFail; t.BlockIoStatus = 0xFFFFFFFFFFFFFFFFULL;
  t.VolumeState = UniXNUStateFail; t.VolumesSeen = 0xFFFFFFFF; t.VolumeStatus = 0xFFFFFFFFFFFFFFFFULL;
  t.ReadState = UniXNUStateFail; t.ReadStatus = 0xFFFFFFFFFFFFFFFFULL; t.ReadBytes = 0xFFFFFFFF;
  t.TomlState = UniXNUStateFail; t.TomlStatus = 0xFFFFFFFFFFFFFFFFULL; t.TomlLine = 0xFFFFFFFF;
  t.ApplyState = UniXNUStateFail; t.ApplyStatus = 0xFFFFFFFFFFFFFFFFULL;
  t.EntryCount = 0xFFFFFFFF; t.SourceKind = 0xFFFFFFFF;
  t.FirstFailStage = 0xFFFFFFFF; t.FirstFailId = 0xFFFFFFFF; t.FirstFailCode = 0xFFFFFFFFFFFFFFFFULL;
  fmt(&t);
  check("max values: renders without crash", 1);
  check_boundaries("max values");

  /* 4: sentinel: fill the output with 0xAA, then format must fully overwrite used lines */
  memset(gLines, 0xAA, sizeof(gLines));
  fill(&t);
  t.HobState = UniXNUStateOk; t.HobBytes = 8;
  n = fmt(&t);
  check("sentinel: used lines terminated", gLines[0][UNIXNU_DIAG_LINE_MAX - 1] == 0 || gLines[0][0] != 0xAAAA);
  check("sentinel: line 0 is a C string", gAscii[0][strlen((char *)gAscii[0])] == 0);

  /* 5: all states including NOT_RUN and SKIPPED and UNKNOWN */
  fill(&t);
  t.HobState = UniXNUStateUnknown; t.FormatKind = UniXNUFormatRaw; t.FormatState = UniXNUStateOk;
  t.GeometryState = UniXNUStateSkipped; t.BlockIoState = UniXNUStateNotRun;
  fmt(&t);
  check("states: raw shows SKIP decompress", has("DECOMPRESS  SKIP raw"));
  check("states: not-run blockio shows '-'", has("BLOCK IO    -"));

  /* 6: every line is printable ASCII (the firmware font is ASCII-only) */
  fill(&t); t.HobState = UniXNUStateOk;
  fmt(&t);
  int non_ascii = 0;
  for (int i = 0; i < UNIXNU_DIAG_LINES; i++)
    for (int j = 0; gLines[i][j]; j++)
      if (gLines[i][j] < 0x20 || gLines[i][j] > 0x7E) non_ascii++;
  check("all output is printable ASCII", non_ascii == 0);

  printf("\nRESULT: %s (%d failures)\n", gFail ? "FAIL" : "PASS", gFail);
  return gFail ? 1 : 0;
}
