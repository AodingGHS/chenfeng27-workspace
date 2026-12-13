#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/darwinboot-gptcount.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
F="$HOME/UniXNU/drivers/DarwinBoot/DarwinBootPkg/Driver/DarwinBoot.c"
cp -f "$F" "$W/build-logs/DarwinBoot.c.before-gptcount"

python3 - "$F" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()

anchor = '''  if (EFI_ERROR (Status)) {
    Print (L"DARWINBOOT: no partition info protocol (%r); fastboot not armed\\n", Status);
    return;
  }
'''
add = '''  if (EFI_ERROR (Status)) {
    Print (L"DARWINBOOT: no partition info protocol (%r); fastboot not armed\\n", Status);
    return;
  }
  {
    UINTN AbNames = 0;
    UINTN GptNames = 0;
    UINTN FirstBoot = MAX_UINTN;
    for (Index = 0; Index < Count; Index++) {
      CHAR16 *Name;
      UINTN   Len;
      Info = NULL;
      if (EFI_ERROR (gBS->HandleProtocol (Handles[Index], &gEfiPartitionInfoProtocolGuid, (VOID **)&Info)) ||
          (Info == NULL) || (Info->Type != PARTITION_TYPE_GPT)) {
        continue;
      }
      GptNames++;
      Name = Info->Info.Gpt.PartitionName;
      Len  = StrLen (Name);
      if ((Len >= 2) && (Name[Len - 2] == L'_') && ((Name[Len - 1] == L'a') || (Name[Len - 1] == L'b'))) {
        AbNames++;
        if (FirstBoot == MAX_UINTN) {
          FirstBoot = Index;
        }
      }
    }
    Print (L"DARWINBOOT: gpt %lu partition(s), %lu with _a/_b suffix\\n", (UINT64)GptNames, (UINT64)AbNames);
    if (FirstBoot != MAX_UINTN) {
      if (!EFI_ERROR (gBS->HandleProtocol (Handles[FirstBoot], &gEfiPartitionInfoProtocolGuid, (VOID **)&Info)) &&
          (Info != NULL)) {
        Print (L"DARWINBOOT: e.g. %s\\n", Info->Info.Gpt.PartitionName);
      }
    }
  }
'''
assert anchor in t
t = t.replace(anchor, add, 1)
p.write_text(t)
print('added GPT _a/_b suffix census')
PY

echo "=== the census block ==="
sed -n '/gpt %lu partition(s)/,+8p' "$F"
echo "DARWINBOOT_GPTCOUNT_DONE"
