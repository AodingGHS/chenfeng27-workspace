#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/darwinboot-autoreset.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
F="/home/sx/UniXNU/drivers/DarwinBoot/DarwinBootPkg/Driver/DarwinBoot.c"
cp -f "$F" "$W/build-logs/DarwinBoot.c.before-autoreset"
python3 - "$F" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()

# 1. the marker path is derived from the kernel path, so it always sits next to the payload
old = '''  {
    UINT8 *Marker = NULL;
    UINTN  MarkerSize = 0;
    if (!EFI_ERROR (ReadFile (Root, L"\\\\EFI\\\\UniXNU\\\\Payloads\\\\fastboot", 64, (VOID **)&Marker, &MarkerSize))) {
      if (Marker != NULL) { FreePool (Marker); }
      Print (L"DARWINBOOT: fastboot marker present\\n");
      RebootToFastboot ();
    }
  }'''
new = '''  {
    CHAR16  MarkerPath[256];
    UINTN   Length;
    UINT8  *Marker;
    UINTN   MarkerSize;

    Length = StrLen (Request->KernelPath);
    if ((Length > 0) && (Length < 240)) {
      CopyMem (MarkerPath, Request->KernelPath, Length * sizeof (CHAR16));
      MarkerPath[Length] = 0;
      while ((Length > 0) && (MarkerPath[Length - 1] != L'\\\\')) {
        Length--;
      }
      StrCpyS (&MarkerPath[Length], 256 - Length, L"fastboot");
      Marker     = NULL;
      MarkerSize = 0;
      if (!EFI_ERROR (ReadFile (Root, MarkerPath, 64, (VOID **)&Marker, &MarkerSize))) {
        if (Marker != NULL) {
          FreePool (Marker);
        }
        Print (L"DARWINBOOT: fastboot marker %s: writing boot-fastboot, booting on\\n", MarkerPath);
        WriteFastbootBcb ();
      }
    }
  }'''
assert old in t, 'marker block'
t = t.replace(old, new, 1)

# 2. split the BCB write from the reset: writing only, so the kernel's own reset lands in fastboot
old = '''static EFI_STATUS
RebootToFastboot (
  VOID
  )'''
new = '''static EFI_STATUS WriteFastbootBcb (VOID);

static EFI_STATUS
RebootToFastboot (
  VOID
  )'''
assert old in t, 'reboot prototype anchor'
t = t.replace(old, new, 1)

old = '''        status = disk->WriteBlocks (disk, disk->Media->MediaId, entries[entry].First, sizeof (bcb), bcb);
        if (!EFI_ERROR (status)) {
          disk->FlushBlocks (disk);
          Print (L"DARWINBOOT: resetting to fastboot\\n");
          gST->RuntimeServices->ResetSystem (EfiResetCold, EFI_SUCCESS, 0, NULL);
          CpuDeadLoop ();
        }'''
new = '''        status = disk->WriteBlocks (disk, disk->Media->MediaId, entries[entry].First, sizeof (bcb), bcb);
        if (!EFI_ERROR (status)) {
          disk->FlushBlocks (disk);
          FreePool (entries);
          FreePool (handles);
          return EFI_SUCCESS;
        }'''
assert old in t, 'write block'
t = t.replace(old, new, 1)

# 3. the plain-BCB helper and the reset variant
old = '''  FreePool (handles);
  return EFI_NOT_FOUND;
}

'''
new = '''  FreePool (handles);
  return EFI_NOT_FOUND;
}

static EFI_STATUS
WriteFastbootBcb (
  VOID
  )
{
  return RebootToFastboot ();   // writes the block only; the caller decides about resetting
}

static VOID
ResetToFastboot (
  VOID
  )
{
  if (!EFI_ERROR (WriteFastbootBcb ())) {
    Print (L"DARWINBOOT: resetting to fastboot\\n");
  }
  gST->RuntimeServices->ResetSystem (EfiResetCold, EFI_SUCCESS, 0, NULL);
  CpuDeadLoop ();
}

'''
assert old in t, 'helper anchor'
t = t.replace(old, new, 1)
p.write_text(t)
print('marker path derived; BCB write split from reset')
PY
grep -n 'WriteFastbootBcb\|ResetToFastboot\|marker %s' "$F" | head -8
echo "DARWINBOOT_AUTORESET_DONE"
