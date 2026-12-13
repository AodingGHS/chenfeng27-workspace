#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/ufs-adopt-query.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
F="$HOME/chenfeng-local/drivers/NativeUfs/NativeUfs.cpp"
cp -f "$F" "$W/build-logs/NativeUfs.cpp.before-aq"
python3 - "$F" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
old = '''  if (adoptBreak == 1) {'''
new = '''  if (adoptBreak == 2) {
    // One QUERY REQUEST only: UTP, no data DMA. It tells a dead UTP path apart from a broken
    // data/DMA path.
    uint32_t before = 0xdead0001U, after = 0xdead0002U, resp = 0;
    query (1, 0x03, 0x02, &before, &resp);
    const uint8_t *r = virt + ucdOffset + rspOffset;
    panic ("NATIVE_UFS adopt query: value=%08x resp=%02x hcs=%08x is=%08x db=%08x rsr=%08x utrd2=%08x",
           before, resp, read32 (hc, 0x30), read32 (hc, 0x20), read32 (hc, 0x58), read32 (hc, 0x60),
           *reinterpret_cast<volatile uint32_t *> (virt + 8));
  }
  if (adoptBreak == 1) {'''
assert old in t, 'adopt break 1'
p.write_text(t.replace(old, new, 1))
print('adopt-break=2 (single query) added')
PY
grep -n 'adoptBreak == 2' "$F" | head -2
echo "UFS_ADOPT_QUERY_DONE"
