#!/usr/bin/env bash
set -u
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
cd "$W"
echo "=== untracked files by extension (count) ==="
git status --porcelain 2>/dev/null | grep '^??' | sed 's/^?? //' | sed 's/.*\.//' | sort | uniq -c | sort -rn | head -25
echo
echo "=== untracked files by top dir ==="
git status --porcelain 2>/dev/null | grep '^??' | sed 's/^?? //' | cut -d/ -f1-2 | sort | uniq -c | sort -rn | head -30
echo
echo "=== binary / large untracked candidates ==="
git status --porcelain 2>/dev/null | grep '^??' | sed 's/^?? //' | while read -r f; do
  case "$f" in
    *.efi|*.bin|*.img|*.dll|*.exe|*.so|*.a|*.o|*.zip|*.gz|*.xz|*.7z|*.macho|*.dylib|*.deb|*.jar|*.pdf|*.docx|*.pptx|*.xlsx) echo "BIN  $f" ;;
    *) sz=$(stat -c%s "$f" 2>/dev/null || echo 0); [ "$sz" -gt 1000000 ] && echo "BIG  $sz $f" ;;
  esac
done | head -40
echo
echo "=== staged files (A) ==="
git status --porcelain 2>/dev/null | grep '^A ' | head -20
echo
echo "=== 4 modified files ==="
git status --porcelain 2>/dev/null | grep '^ M\|^M ' | head -10
echo
echo "=== device-repos status ==="
for d in "$W"/device-repos/*/; do
  [ -d "$d/.git" ] || continue
  echo "--- $d"
  ( cd "$d" && git remote -v 2>/dev/null | head -2 && git branch --show-current 2>/dev/null && echo "  changes: $(git status --porcelain 2>/dev/null | wc -l)" && git log --oneline -1 2>/dev/null )
done
