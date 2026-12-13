#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/bzero-patch-repo.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

TREE="$HOME/UniXNU/out/chenfeng/tree/.cache/xnu-work"
cd "$TREE" || exit 1
F="osfmk/arm64/bzero.s"

python3 - "$F" <<'PYEOF'
import sys
p = sys.argv[1]
s = open(p, encoding="utf-8").read()
if "CHENFENG_NO_ZVA" in s:
    print("already patched")
    raise SystemExit(0)
old = "0:  dc      zva,     x3       // zero cacheline\n"
new = ("0:  // CHENFENG_NO_ZVA: 'dc zva' takes a level-3 permission fault on the\n"
       "    // pages this kernel zeroes, so zero the cacheline with stores instead.\n"
       "    stp     x1,      x1, [x3]\n"
       "    stp     x1,      x1, [x3, #16]\n"
       "    stp     x1,      x1, [x3, #32]\n"
       "    stp     x1,      x1, [x3, #48]\n")
if old not in s:
    raise SystemExit("bzero zva line not found")
open(p, "w", encoding="utf-8", newline="\n").write(s.replace(old, new, 1))
print("bzero.s: dc zva -> stores")
PYEOF
grep -n -A4 "CHENFENG_NO_ZVA" "$F" | head -8

echo "== capture as a repo patch =="
git diff -- "$F" > "$HOME/UniXNU/patches/xnu/zzzz-chenfeng-bzero.patch"
wc -l "$HOME/UniXNU/patches/xnu/zzzz-chenfeng-bzero.patch"
git checkout -- "$F" 2>/dev/null
echo "BZERO_PATCH_REPO_DONE"
