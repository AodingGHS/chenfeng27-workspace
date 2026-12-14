STATIC
EFI_STATUS
OpenRoot (
  IN  EFI_HANDLE         Volume,
  OUT EFI_FILE_PROTOCOL  **Root
  )
{
  EFI_STATUS                       Status;
  EFI_SIMPLE_FILE_SYSTEM_PROTOCOL  *Fs;

  if (Volume == NULL) {
    return EFI_NOT_FOUND;
  }

  P6Step ("SFS");
  Status = gBS->HandleProtocol (Volume, &gEfiSimpleFileSystemProtocolGuid, (VOID **)&Fs);
  if (EFI_ERROR (Status)) {
    return Status;
  }

  P6Step ("ROOT");
  return Fs->OpenVolume (Fs, Root);
}

STATIC
EFI_STATUS
OpenPath (
  IN  EFI_HANDLE         Volume,
  IN  CONST CHAR16       *Path,
  OUT EFI_FILE_PROTOCOL  **File
  )
{
  EFI_STATUS         Status;
  EFI_FILE_PROTOCOL  *Root;

  Status = OpenRoot (Volume, &Root);
  if (EFI_ERROR (Status)) {
    return Status;
  }

  P6Step ("OPEN");
  Status = Root->Open (Root, File, (CHAR16 *)Path, EFI_FILE_MODE_READ, 0);
  Root->Close (Root);
  return Status;
}

STATIC
EFI_FILE_INFO *
GetInfo (
  IN EFI_FILE_PROTOCOL  *File
  )
{
  EFI_STATUS     Status;
  UINTN          Size;
  EFI_FILE_INFO  *Info;

  Size   = 0;
  P6Step ("SIZE");
  Status = File->GetInfo (File, &gEfiFileInfoGuid, &Size, NULL);
  if (Status != EFI_BUFFER_TOO_SMALL) {
    P6Error (Status);
    return NULL;
  }

  P6Step ("POOL");
  Info = AllocatePool (Size);
  if (Info == NULL) {
    P6Error (EFI_OUT_OF_RESOURCES);
    return NULL;
  }

  P6Step ("INFO");
  Status = File->GetInfo (File, &gEfiFileInfoGuid, &Size, Info);
  if (EFI_ERROR (Status)) {
    P6Error (Status);
    FreePool (Info);
    return NULL;
  }

  return Info;
}

EFI_STATUS
UniXNUReadFile (
  IN  EFI_HANDLE    Volume,
  IN  CONST CHAR16  *Path,
  OUT VOID          **Buffer,
  OUT UINTN         *Size
  )
{
  EFI_STATUS         Status;
  EFI_FILE_PROTOCOL  *File;
  EFI_FILE_INFO      *Info;
  UINTN              ReadSize;
  VOID               *Data;

  *Buffer = NULL;
  *Size   = 0;

  Status = OpenPath (Volume, Path, &File);
  if (EFI_ERROR (Status)) {
    return Status;
  }

  Info = GetInfo (File);
  if (Info == NULL) {
    File->Close (File);
    return EFI_DEVICE_ERROR;
  }

  P6Step ("DIR");
  if ((Info->Attribute & EFI_FILE_DIRECTORY) != 0) {
    FreePool (Info);
    File->Close (File);
    return EFI_NOT_FOUND;
  }

  ReadSize = (UINTN)Info->FileSize;
  FreePool (Info);

  //
  // One spare zero byte so text files can be treated as C strings.
  //
  P6Step ("DATA");
  Data = AllocateZeroPool (ReadSize + 1);
  if (Data == NULL) {
    File->Close (File);
    return EFI_OUT_OF_RESOURCES;
  }

  P6Step ("READ");
  Status = File->Read (File, &ReadSize, Data);
  File->Close (File);
  if (EFI_ERROR (Status)) {
    FreePool (Data);
    return Status;
  }

  *Buffer = Data;
  *Size   = ReadSize;
  return EFI_SUCCESS;
}