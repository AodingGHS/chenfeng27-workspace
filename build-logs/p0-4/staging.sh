#!/usr/bin/env bash
# P0-4 step 1: create an independent staging copy of the exact build snapshot.
set -eu
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
O="$W/build-logs/p0-4"
S="/home/sx/chenfeng-local/p04diag"
B=/home/sx/chenfeng-local/firstboot.G9qMloTC
LOG="$O/staging.log"
exec >"$LOG" 2>&1
echo "staging at $(date -Iseconds)"
echo
rm -rf "$S"
mkdir -p "$S/mu" "$S/drivers/DarwinBoot"
echo "=== copy package (source) ==="
tar -C "$B" -cf - package | tar -C "$S" -xf -
echo "=== copy drivers/DarwinBoot (source) ==="
tar -C "$B/drivers" -cf - DarwinBoot | tar -C "$S/drivers" -xf -
echo "=== copy mu (source only: exclude Build, .git, .venv) ==="
tar -C "$B/mu" --exclude=./Build --exclude=.git --exclude=./.venv --exclude=./Conf/.cache -cf - . | tar -C "$S/mu" -xf -
echo
echo "=== staging size ==="
du -sh "$S" "$S/mu" "$S/package" "$S/drivers" 2>/dev/null
echo
echo "=== staging tree top ==="
ls -la "$S" "$S/mu" | head -25
echo
echo "=== baseline source digests (staging copy) ==="
sha256sum "$S/package/UniXNUPkg/Driver/UniXNURamDiskDxe/UniXNURamDiskDxe.c" \
          "$S/package/UniXNUPkg/Library/UniXNULib/Config.c" \
          "$S/package/UniXNUPkg/Library/UniXNULib/Main.c" \
          "$S/package/UniXNUPkg/Library/UniXNULib/Internal.h" \
          "$S/package/UniXNUPkg/Library/UniXNULib/UniXNULib.inf" \
          "$S/package/UniXNUPkg/Application/UniXNU/UniXNU.inf"
echo "STAGING_DONE"
