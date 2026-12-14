#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/display-add.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1

# 1) add the framebuffer descriptor to the board DTS (explicit GOP handoff geometry).
python3 - "$W/device-repos/UniXNU-chenfeng27/dts/chenfeng27.dts" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
if 'framebuffer@e3940000' in t:
    print('framebuffer node already present')
    raise SystemExit(0)
anchor = '    memory@8c0000000 {'
assert anchor in t
node = (
    '    // Early GOP framebuffer, set up by the Mu firmware (Display_Reserved 0xE3940000 + 0x02B00000)\n'
    '    // and handed to XNU through boot args Video[6]. Geometry 1236x2750, depth 32, stride 4944;\n'
    '    // the frame (4944*2750 = 13,596,000 bytes) fits inside the 43 MiB splash region. This is the\n'
    '    // chenfeng firmware address, not a copied sheng/iPad calibration.\n'
    '    framebuffer@e3940000 {\n'
    '        compatible = "simple-framebuffer";\n'
    '        reg = <0x0 0xe3940000 0x0 0xcf87a0>;\n'
    '        width = <1236>;\n'
    '        height = <2750>;\n'
    '        stride = <4944>;\n'
    '        format = "a8r8g8b8";\n'
    '        status = "okay";\n'
    '    };\n\n'
)
t = t.replace(anchor, node + anchor, 1)
p.write_text(t)
print('framebuffer node added')
PY

echo
echo "=== resulting dts (head) ==="
sed -n '1,40p' "$W/device-repos/UniXNU-chenfeng27/dts/chenfeng27.dts"
echo "DISPLAY_ADD_DONE"
