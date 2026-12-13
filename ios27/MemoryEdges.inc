// Called after MrInspect validates the descriptor geometry. No reads of mapped RAM.
#define EDGE_MAX 17
typedef struct {
  UINT64 Start;
  UINT64 End;
  UINT32 Type;
  UINT32 Rt;
} MR_EDGE;

STATIC UINTN
MrEdges (CONST UINT8 *Map, UINTN Size, UINTN Stride, MR_EDGE *Rows)
{
  EFI_MEMORY_DESCRIPTOR D;
  MR_EDGE E, Last = {0,0,0,0};
  UINTN I, J, Total = 0;
  for (I = 0; I < Size; I += Stride) {
    CopyMem (&D, Map + I, sizeof (D));
    E.Start = D.PhysicalStart;
    E.End = E.Start + D.NumberOfPages * 4096;
    if (E.End <= mMrRows[13][0] || E.Start >= mMrRows[13][1]) { continue; }
    E.Type = D.Type;
    E.Rt = (UINT32)((D.Attribute & EFI_MEMORY_RUNTIME) != 0);
    if (!Total || E.Start > Last.Start) { Last = E; }
    J = MIN (Total, EDGE_MAX);
    while (J && Rows[J-1].Start > E.Start) {
      if (J < EDGE_MAX) { Rows[J] = Rows[J-1]; }
      J--;
    }
    if (J < EDGE_MAX) { Rows[J] = E; }
    Total++;
  }
  if (Total > EDGE_MAX) { Rows[EDGE_MAX-1] = Last; }
  return Total;
}

#ifndef MR_HOST
STATIC VOID
MrShow (VOID)
{
  EFI_MEMORY_DESCRIPTOR *Map = NULL;
  UINTN Capacity = 0, Size = 0, Key = 0, Stride = 0, Total, I;
  MR_COUNTS Counts[MR_COUNT];
  MR_EDGE Rows[EDGE_MAX];
  CHAR16 Text[80];
  EFI_STATUS Status;

  Status = GetMap (&Map, &Capacity, &Size, &Key, &Stride);
  if (EFI_ERROR (Status) || !MrInspect ((CONST UINT8 *)Map, Size, Stride, Counts)) {
    if (Map != NULL) { FreePool (Map); }
    MrScreen (0, L"MR3 INVALID MAP - PHOTO NOW");
    return;
  }
  Total = MrEdges ((CONST UINT8 *)Map, Size, Stride, Rows);
  FreePool (Map);
  UnicodeSPrint (Text, sizeof (Text), L"MR3 CHENFENG  MAP=%u STRIDE=%u HITS=%u",
                 (UINT32)(Size / Stride), (UINT32)Stride, (UINT32)Total);
  MrScreen (0, Text);
  UnicodeSPrint (Text, sizeof (Text), L"WINDOW %lx - %lx", mMrRows[13][0], mMrRows[13][1]);
  MrScreen (1, Text);
  MrScreen (2, L"ID START HEX    END EXCL HEX   TYPE HEX RT");
  for (I = 0; I < MIN (Total, EDGE_MAX); I++) {
    UnicodeSPrint (Text, sizeof (Text), L"%02u %012lx %012lx %08x %u",
      (UINT32)(I == EDGE_MAX-1 ? Total : I+1), Rows[I].Start, Rows[I].End, Rows[I].Type, Rows[I].Rt);
    MrScreen (3 + I, Text);
  }
  UnicodeSPrint (Text, sizeof (Text), L"KiB COVER=%u TYPE7=%u RT=%u",
    (UINT32)(Counts[13].Covered / 1024), (UINT32)(Counts[13].Conventional / 1024),
    (UINT32)(Counts[13].Runtime / 1024));
  MrScreen (3 + MIN (Total, EDGE_MAX), Text);
  MrScreen (4 + MIN (Total, EDGE_MAX), Total > EDGE_MAX ?
            L"PARTIAL FIRST 16 AND LAST" : L"FULL LIST - PRE MENU ONLY");
  MrScreen (5 + MIN (Total, EDGE_MAX), L"MR3 END - PHOTO NOW - MENU IN 120s");
}
#endif
