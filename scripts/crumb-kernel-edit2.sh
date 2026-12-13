#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/crumb-kernel-edit2.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1

X="$HOME/UniXNU/out/chenfeng/tree/.cache/xnu-work"
F="$X/osfmk/arm64/start.s"
cp -f /tmp/start.s.kcrumb.orig "$F"
echo "restored: $(sha256sum "$F")"

python3 - "$F" <<'PY'
import sys, pathlib

path = pathlib.Path(sys.argv[1])
text = path.read_text()
needle = 'LEXT(start_first_cpu)\n'
at = text.index(needle) + len(needle)
block = '''\t//
\t// chenfeng bring-up breadcrumb: the first thing the cold-boot entry
\t// routine does.  Paint a green bar (0x0000FF00 at 32 bpp) at rows
\t// 64..127, columns 0..511 of the framebuffer DarwinBoot handed over in
\t// boot_args.Video.  MMU, caches and interrupts are off here, x0 is the
\t// boot_args physical address, and everything below is scratch.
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
print('inserted %d bytes at the front of start_first_cpu' % len(block))
PY

echo "after: $(sha256sum "$F")"
echo
echo "=== diff ==="
diff -u /tmp/start.s.kcrumb.orig "$F" || true
echo
echo "=== verify the entry trampoline is pristine ==="
grep -n -A2 "^LEXT(_start)" "$F"
echo "CRUMB_KERNEL_EDIT2_DONE"
