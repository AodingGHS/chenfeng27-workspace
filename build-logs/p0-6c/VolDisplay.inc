STATIC VOID
P6Display (CHAR16 Lines[][UNIXNU_DIAG_LINE_MAX])
{
  UINTN I;
  P6_ROW *R;
  STATIC CONST CHAR8 *Names[] = { "Self", "V1", "V2", "V3", "V4", "V5", "V6", "V+" };
#define SHOW(N, ...) UnicodeSPrint (Lines[N], sizeof (Lines[0]), __VA_ARGS__)

  if (gP6.Enumerated) {
    SHOW (2, L"ENUM %016lx count=%lu", (UINT64)gP6.EnumCode, (UINT64)gP6.Count);
  } else {
    SHOW (2, L"ENUM -");
  }
  for (I = 0; I <= 7; I++) {
    R = I == 7 ? &gP6.Extra : &gP6.Rows[I];
    if (R->Op == NULL) {
      SHOW (3 + I, L"%a -", Names[I]);
    } else if (R->HasCode) {
      SHOW (3 + I, L"%a %c%c FAIL %a %016lx", Names[I], R->Path,
            R->Duplicate ? '*' : ' ', R->Op, (UINT64)R->Code);
    } else {
      SHOW (3 + I, L"%a %c%c OK bytes=%lu", Names[I], R->Path,
            R->Duplicate ? '*' : ' ', (UINT64)R->Bytes);
    }
  }
  SHOW (13, L"SCAN %lu %a RAM=%a", (UINT64)gP6.Tried,
        gP6.Tried > 6 ? "OVERFLOW" : "", gP6.Matches ? "seen" : "?");
  if (!gP6.Applied) {
    SHOW (14, L"SELECT - APPLY -");
  } else {
    SHOW (14, L"SELECT %a%lu APPLY %a", gP6.Selected ? "V" : "Self=",
          (UINT64)gP6.Selected, gP6.Invalid ? "FAIL" : "OK");
  }
  if (gP6.Parsed) {
    SHOW (15, L"TOML %a %016lx", EFI_ERROR (gP6.ParseCode) ? "FAIL" : "OK",
          (UINT64)gP6.ParseCode);
  } else {
    SHOW (15, L"TOML -");
  }
  SHOW (17, L"R=ram C=child ?=unknown *=repeat");
  SHOW (18, L"-=not run V+=last overflow");
#undef SHOW
}
