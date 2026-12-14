#!/usr/bin/env bash
# P0-4: produce the source diff (staging vs snapshot) + the artifact manifest.
set -eu
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
O="$W/build-logs/p0-4"
S=/home/sx/chenfeng-local/p04diag
B=/home/sx/chenfeng-local/firstboot.G9qMloTC
LOG="$O/diff-manifest.log"
exec >"$LOG" 2>&1
cd "$W"
echo "diff at $(date -Iseconds)"
echo
echo "=== source diff (staging vs baseline snapshot) ==="
DIFF="$O/source.diff"
: > "$DIFF"
for rel in \
  package/UniXNUPkg/Driver/UniXNURamDiskDxe/UniXNURamDiskDxe.c \
  package/UniXNUPkg/Driver/UniXNURamDiskDxe/UniXNURamDiskDxe.inf \
  package/UniXNUPkg/Library/UniXNULib/Config.c \
  package/UniXNUPkg/Library/UniXNULib/Internal.h \
  package/UniXNUPkg/Library/UniXNULib/Main.c \
  package/UniXNUPkg/Library/UniXNULib/Ui.c \
  package/UniXNUPkg/Library/UniXNULib/UniXNULib.inf \
  package/UniXNUPkg/UniXNUPkg.dec; do
  diff -u "$B/$rel" "$S/$rel" >> "$DIFF" 2>/dev/null || true
done
echo "--- new files:"
for rel in \
  package/UniXNUPkg/Include/Protocol/UniXNUDiag.h \
  package/UniXNUPkg/Library/UniXNULib/DiagFormat.c \
  package/UniXNUPkg/Library/UniXNULib/DiagRender.c; do
  echo "+++ $rel ($(stat -c%s "$S/$rel") bytes)" >> "$DIFF"
done
wc -l "$DIFF"
echo
echo "=== changed files summary ==="
for rel in \
  package/UniXNUPkg/Driver/UniXNURamDiskDxe/UniXNURamDiskDxe.c \
  package/UniXNUPkg/Driver/UniXNURamDiskDxe/UniXNURamDiskDxe.inf \
  package/UniXNUPkg/Library/UniXNULib/Config.c \
  package/UniXNUPkg/Library/UniXNULib/Internal.h \
  package/UniXNUPkg/Library/UniXNULib/Main.c \
  package/UniXNUPkg/Library/UniXNULib/Ui.c \
  package/UniXNUPkg/Library/UniXNULib/UniXNULib.inf \
  package/UniXNUPkg/UniXNUPkg.dec; do
  h1=$(sha256sum "$B/$rel" 2>/dev/null | cut -d' ' -f1)
  h2=$(sha256sum "$S/$rel" 2>/dev/null | cut -d' ' -f1)
  printf '%-70s %s\n' "$rel" "$([ "$h1" = "$h2" ] && echo unchanged || echo CHANGED)"
done
echo
echo "=== result.json placeholder values ==="
sha256sum "$W/out/Mu-chenfeng-p04-diag.img"
stat -c%s "$W/out/Mu-chenfeng-p04-diag.img" 2>/dev/null || true
echo "DIFF_MANIFEST_DONE"
