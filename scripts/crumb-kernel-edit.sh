#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/crumb-kernel-edit.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1

X="$HOME/UniXNU/out/chenfeng/tree/.cache/xnu-work"
F="$X/osfmk/arm64/start.s"
cp -f "$F" /tmp/start.s.kcrumb.orig
echo "before: $(sha256sum "$F")"

python3 - "$F" <<'PY'
import sys, pathlib

path = pathlib.Path(sys.argv[1])
text = path.read_text()
if 'chenfeng bring-up breadcrumb #2' in text:
    print('crumb already present; nothing to do')
    raise SystemExit
needle = '\t.globl EXT(_start)\nLEXT(_start)\n'
at = text.index(needle) + len(needle)
block = '''\t//
\t// chenfeng bring-up breadcrumb #2: this is the first kernel instruction
\t// that runs.  Paint a green bar (0x0000FF00 at 32 bpp) at rows 64..127,
\t// columns 0..511 of the framebuffer DarwinBoot handed over in
\t// boot_args.Video.  MMU, caches and interrupts are all off here, x0 is
\t// the boot_args physical address, and everything below is scratch.
\t//
\tmov\tx9, x0\t\t\t\t// boot_args, physical
\tldr\tx10, [x9, #0x28]\t\t// Video.v_baseAddr
\tcbz\tx10, 1f
\tldr\tx11, [x9, #0x50]\t\t// Video.v_depth
\tand\tw11, w11, #0xff
\tcmp\tw11, #32
\tb.ne\t1f
\tldr\tx12, [x9, #0x38]\t\t// Video.v_rowBytes
\tcmp\tx12, #2048
\tb.lo\t1f
\tmov\tx13, #64\t\t\t// first row below DarwinBoot's magenta block
\tmov\tx14, #64\t\t\t// 64 rows
\tmovz\tw15, #0xff00\t\t\t// 0x0000FF00, one green pixel
2:\tmadd\tx16, x13, x12, x10\t\t// row address
\tmov\tx17, #256\t\t\t// 256 * 8 bytes = 512 pixels
3:\tstp\tw15, w15, [x16], #8
\tsubs\tx17, x17, #1
\tb.ne\t3b
\tadd\tx13, x13, #1
\tsubs\tx14, x14, #1
\tb.ne\t2b
1:
'''
path.write_text(text[:at] + block + text[at:])
print('inserted %d bytes after LEXT(_start)' % len(block))
PY

echo "after: $(sha256sum "$F")"
echo
echo "=== diff ==="
diff -u /tmp/start.s.kcrumb.orig "$F" || true
echo
echo "=== what else changed in the tree? ==="
git -C "$X" status --porcelain -- osfmk/arm64/start.s
echo "CRUMB_KERNEL_EDIT_DONE"
