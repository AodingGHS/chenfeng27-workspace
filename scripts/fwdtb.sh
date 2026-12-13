#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/fwdtb.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

W="/mnt/e/新建文件夹 (2)"
F="$W/out/chenfeng-firmware.dtb"
echo "== how many FDTs are concatenated =="
python3 - "$F" <<'EOF'
import sys, pathlib
b = pathlib.Path(sys.argv[1]).read_bytes()
offs = []
i = 0
while True:
    i = b.find(b"\xd0\x0d\xfe\xed", i)
    if i < 0:
        break
    offs.append(i)
    i += 4
print("FDT magic at", [hex(o) for o in offs][:10], "count", len(offs))
import struct
for o in offs[:5]:
    total, = struct.unpack_from(">I", b, o + 4)
    print(f"  @0x{o:x} totalsize {total}")
EOF

echo "== first 4 KiB of strings: model / compatible hints =="
strings -n 6 "$F" | grep -i -m 20 -E "chenfeng|cliffs|qcom,msm-id|board-id|panel|synaptics" 

echo "== decompile the first FDT and pull the interesting bits =="
python3 - "$F" <<'EOF'
import sys, pathlib, struct
b = pathlib.Path(sys.argv[1]).read_bytes()
total, = struct.unpack_from(">I", b, 4)
pathlib.Path("/tmp/fw0.dtb").write_bytes(b[:total])
print("first dtb ->", total, "bytes")
EOF
dtc -I dtb -O dts /tmp/fw0.dtb -o /tmp/fw0.dts 2>&1 | head -5
echo "-- model / compatible --"
grep -m 5 -E "model|compatible" /tmp/fw0.dts | head -8
echo "-- /chosen --"
grep -n -A8 "chosen" /tmp/fw0.dts | head -20
echo "FWDTB_DONE"
