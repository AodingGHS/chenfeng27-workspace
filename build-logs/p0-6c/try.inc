STATIC
BOOLEAN
TryVolume (
  IN UNIXNU_CONFIG   *Config,
  IN EFI_HANDLE  Volume
  )
{
  EFI_STATUS  Status;
  CHAR8       *Text;
  UINTN       Size;
  TOML_NODE   *Root;
  CHAR8       Error[96];

  P6Begin (Volume);
  Status = UniXNUReadFile (Volume, (CONST CHAR16 *)PcdGetPtr (PcdUniXNUConfigPath), (VOID **)&Text, &Size);
  P6End (Status, Size);
  if (EFI_ERROR (Status)) {
    gDiagConfig.ReadState  = gDiagConfig.ReadState == UniXNUStateOk ? UniXNUStateOk : UniXNUStateFail;
    if (gDiagConfig.ReadStatus == 0) {
      gDiagConfig.ReadStatus = Status;
    }
    DiagConfigFail (UniXNUStageConfigRead, 0, Status);
    return FALSE;
  }

  gDiagConfig.ReadState = UniXNUStateOk;
  gDiagConfig.ReadBytes = (UINT32)Size;

  Config->Volume = Volume;
  Status         = TomlParse (Text, Size, &Root, Error, sizeof (Error));
  gDiagConfig.TomlState  = EFI_ERROR (Status) ? UniXNUStateFail : UniXNUStateOk;
  gDiagConfig.TomlStatus = Status;
  gP6.Parsed = TRUE;
  gP6.ParseCode = Status;
  gDiagConfig.TomlLine   = 0;
  if (EFI_ERROR (Status)) {
    DiagConfigFail (UniXNUStageToml, 0, Status);
  }
  FreePool (Text);
  if (EFI_ERROR (Status)) {
    ConfigError (Config, "unixnu.toml %a", Error);
    return FALSE;
  }

  UniXNULog ("config: loaded %s", (CONST CHAR16 *)PcdGetPtr (PcdUniXNUConfigPath));
  ApplyRoot (Config, Root);
  gDiagConfig.ApplyState = UniXNUStateOk;
  gP6.Applied = TRUE;
  gP6.Invalid = Config->Error[0] != 0;
  gP6.Selected = gP6.Tried;
  gDiagConfig.ApplyStatus = 0;
  gDiagConfig.EntryCount = (UINT32)Config->EntryCount;
  gDiagConfig.VolumeState = UniXNUStateOk;
  gDiagConfig.SourceKind  = UniXNUConfigSourceExternal;
  TomlFree (Root);
  return TRUE;
}

