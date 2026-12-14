P6_TRACE gP6;

VOID
P6Step (CONST CHAR8 *Op)
{
  if (gP6.Active != NULL) {
    gP6.Active->Op = Op;
  }
}

VOID
P6Error (EFI_STATUS Code)
{
  if (gP6.Active != NULL) {
    gP6.Active->HasCode = TRUE;
    gP6.Active->Code = Code;
  }
}

STATIC CHAR8
P6Path (EFI_HANDLE Volume)
{
  STATIC CONST EFI_GUID Guid = {
    0xA9C6827C, 0x1BD8, 0x410C, { 0x88, 0x5A, 0xC4, 0x65, 0x00, 0xF7, 0xD8, 0x36 }
  };
  EFI_DEVICE_PATH_PROTOCOL *P;

  P = Volume == NULL ? NULL : DevicePathFromHandle (Volume);
  if ((P == NULL) || (DevicePathType (P) != HARDWARE_DEVICE_PATH) ||
      (DevicePathSubType (P) != HW_VENDOR_DP) ||
      (DevicePathNodeLength (P) != sizeof (VENDOR_DEVICE_PATH)) ||
      (CompareMem ((UINT8 *)P + sizeof (*P), &Guid, sizeof (Guid)) != 0)) {
    return '?';
  }
  return IsDevicePathEnd (NextDevicePathNode (P)) ? 'R' : 'C';
}

STATIC VOID
P6Begin (EFI_HANDLE Volume)
{
  UINTN Id, I;
  P6_ROW *Row;

  Id = gP6.Enumerated ? ++gP6.Tried : 0;
  Row = Id < 7 ? &gP6.Rows[Id] : &gP6.Extra;
  ZeroMem (Row, sizeof (*Row));
  Row->Handle = Volume;
  Row->Path = P6Path (Volume);
  if (Row->Path != '?') {
    gP6.Matches++;
  }
  for (I = 0; (I < Id) && (I < 7); I++) {
    if ((Volume != NULL) && (Volume == gP6.Rows[I].Handle)) {
      Row->Duplicate = TRUE;
    }
  }
  gP6.Active = Row;
  P6Step ("NULL");
}

STATIC VOID
P6End (EFI_STATUS Status, UINTN Size)
{
  P6_ROW *Row = gP6.Active;

  if (!EFI_ERROR (Status)) {
    Row->Op = "OK";
    Row->Bytes = Size;
  } else if (!Row->HasCode) {
    P6Error (Status);
  }
  gP6.Active = NULL;
}
