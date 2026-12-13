#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/darwinboot-fastboot3.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
F="/home/sx/UniXNU/drivers/DarwinBoot/DarwinBootPkg/Driver/DarwinBoot.c"
python3 - "$F" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
t = t.replace('gRT->ResetSystem (EfiResetCold, EFI_SUCCESS, 0, NULL);',
              'gST->RuntimeServices->ResetSystem (EfiResetCold, EFI_SUCCESS, 0, NULL);', 1)
t = t.replace('if (!EFI_ERROR (ReadFile (Root, L"\\\\EFI\\\\UniXNU\\\\Payloads\\\\fastboot", 64, &Marker, &MarkerSize))) {',
              'if (!EFI_ERROR (ReadFile (Root, L"\\\\EFI\\\\UniXNU\\\\Payloads\\\\fastboot", 64, (VOID **)&Marker, &MarkerSize))) {', 1)
p.write_text(t)
print('gRT -> gST->RuntimeServices; ReadFile cast fixed')
PY
grep -n 'RuntimeServices->ResetSystem\|(VOID \*\*)&Marker' "$F" | head -3
echo "DARWINBOOT_FASTBOOT3_DONE"
