#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/crumb-ladder-edit.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1

F="$HOME/UniXNU/out/chenfeng/tree/.cache/xnu-work/osfmk/arm64/start.s"
cp -f "$F" "/mnt/e/新建文件夹 (2)/build-logs/start.s.before-ladder"
echo "before: $(sha256sum "$F")"

python3 - "$F" <<'PY'
import pathlib, sys

path = pathlib.Path(sys.argv[1])
text = path.read_text()

macro = '''/*
 * chenfeng bring-up breadcrumb: a 512x64 bar at ROW of the framebuffer that
 * DarwinBoot handed over in boot_args.Video, so a dead early boot still leaves
 * a mark.  MMU, caches and interrupts are off at every site below, ARGS holds
 * the boot_args physical address, and x9..x17 are scratch at all of them.
 * LO/HI are the two 16-bit halves of the 32-bpp pixel.
 */
\t.macro CHENFENG_CRUMB args, row, lo, hi
\tmov\tx9, \\args\t\t\t// boot_args, physical
\tldr\tx10, [x9, #0x28]\t\t// Video.v_baseAddr
\tcbz\tx10, 9f
\tldr\tx11, [x9, #0x50]\t\t// Video.v_depth
\tand\tw11, w11, #0xff
\tcmp\tw11, #32
\tb.ne\t9f
\tldr\tx12, [x9, #0x38]\t\t// Video.v_rowBytes
\tcmp\tx12, #2048
\tb.lo\t9f
\tmov\tx13, #\\row
\tmov\tx14, #64
\tmovz\tw15, #\\lo
\tmovk\tw15, #\\hi, lsl #16
8:\tmadd\tx16, x13, x12, x10
\tmov\tx17, #256\t\t\t// 256 * 8 bytes = 512 pixels
7:\tstp\tw15, w15, [x16], #8
\tsubs\tx17, x17, #1
\tb.ne\t7b
\tadd\tx13, x13, #1
\tsubs\tx14, x14, #1
\tb.ne\t8b
9:
\t.endm

'''

# 1. the inline block at the head of start_first_cpu becomes the first ladder step
marker = '\t// chenfeng bring-up breadcrumb: the first thing'
start = text.index(marker)
# back up over the opening "\t//\n" line
assert text[start-4:start] == '\t//\n', repr(text[start-4:start])
start -= 4
end = text.index('\n1:\n', start) + len('\n1:\n')
assert 'movz\tw15, #0xff00' in text[start:end]
text = text[:start] + '\tCHENFENG_CRUMB x0, 64, 0xff00, 0x0000\t// A: 绿，入口第一条\n' + text[end:]

# 2. the macro itself, above the routine
anchor = '/*\n * _start_first_cpu\n'
at = text.index(anchor)
text = text[:at] + macro + text[at:]

# 3. B: stacks are set up and the bootstrap page tables are complete
anchor_b = 'Lbootstrap_tables_ready:'
at = text.index(anchor_b)
j = text.index('\n\tb\t\tcommon_start\n', at) + 1
assert text.startswith('\tb\t\tcommon_start\n', j), repr(text[j:j+20])
text = text[:j] + '\tCHENFENG_CRUMB x20, 128, 0xff00, 0x00ff\t// B: 黄，bootstrap 页表建好\n' + text[j:]

# 4. C: about to switch the MMU on
anchor_c = '\tMOV64   x0, SCTLR_EL1_DEFAULT\n'
assert text.count(anchor_c) == 1, text.count(anchor_c)
text = text.replace(anchor_c, '\tCHENFENG_CRUMB x20, 192, 0x0000, 0x00ff\t// C: 红，MMU 打开前\n' + anchor_c, 1)

path.write_text(text)
print('ladder inserted')
PY

echo "after: $(sha256sum "$F")"
echo
echo "=== the three call sites ==="
grep -n "CHENFENG_CRUMB" "$F"
echo
echo "=== entry trampoline still pristine? ==="
sed -n '/^LEXT(_start)/,+2p' "$F"
echo "CRUMB_LADDER_EDIT_DONE"
