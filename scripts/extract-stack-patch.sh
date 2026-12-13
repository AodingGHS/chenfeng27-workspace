#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/extract-stack-patch.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
SRC="$HOME/UniXNU-sheng/patches/xnu-12377/zzzz-sheng-ipados27-bringup.patch"
OUT="$W/device-repos/UniXNU-chenfeng27-probe/patches/xnu/chenfeng-kernel-stack-shift.patch"

python3 - "$SRC" "$OUT" <<'PY'
import pathlib, sys
src, dest = map(pathlib.Path, sys.argv[1:])
text = src.read_text().splitlines(keepends=True)

# Split a combined patch into per-file diffs and keep only osfmk/kern/stack.c.
chunks, current = [], None
for line in text:
    if line.startswith('diff --git '):
        if current:
            chunks.append(current)
        current = [line]
    elif current is not None:
        current.append(line)
if current:
    chunks.append(current)

picked = []
for chunk in chunks:
    header = chunk[0]
    if 'osfmk/kern/stack.c' in header:
        picked.append(chunk)
print('chunks for osfmk/kern/stack.c:', len(picked))
if not picked:
    raise SystemExit('no stack.c chunk found in the sheng patch')

body = ''.join(''.join(chunk) for chunk in picked)
intro = (
    '# Publish unixnu_kernel_stack_shift for XnuPrelink\'s reviewed site on a native 4 KiB kernel.\n'
    '#\n'
    '# AppleMobileFileIntegrity reads PAGE_SHIFT_CONST to bound a stack check; on 16 KiB-page\n'
    '# Apple kernels the lower guard pages keep that reading safe, but on this native 4 KiB kernel\n'
    '# the stack starts inside the aligned allocation, so XnuPrelink binds those reads to this\n'
    '# symbol instead. Its review list rejects the build outright when the symbol is missing.\n'
    '#\n'
    '# Extracted from UniXNU-sheng\'s zzzz-sheng-ipados27-bringup.patch (osfmk/kern/stack.c hunks\n'
    '# only) so the same contract is met without importing that board\'s bring-up code.\n'
    '\n')
dest.write_text(intro + body)
print('wrote', dest, len(body.splitlines()), 'patch lines')
PY

echo
echo "=== head of the extracted patch ==="
head -30 "$OUT"
echo
echo "=== check it applies to the locally prepared tree ==="
X="$HOME/UniXNU/out/chenfeng27/ipados-27.0.1-24A446/chenfeng27/tree/.cache/xnu-work"
if [ -d "$X" ]; then
  (cd "$X" && git apply --check -v "$OUT" 2>&1 | tail -6; echo "check rc=$?")
else
  echo "prepared tree missing: $X"
fi
echo "EXTRACT_STACK_PATCH_DONE"
