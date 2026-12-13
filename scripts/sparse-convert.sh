#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/sparse-convert.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
python3 - <<'PY'
import os, struct, sys

SRC = '/mnt/c/cf/userdata.img'
DST = '/mnt/c/cf/userdata.simg'
BLK = 4096
CHUNK_BLOCKS = 256            # 1 MiB raw chunks
ZERO_RUN_MIN = 8              # merge runs of >= 32 KiB of zeros into a fill chunk

src_size = os.path.getsize(SRC)
total_blocks = (src_size + BLK - 1) // BLK
print('source', src_size, 'bytes', total_blocks, 'blocks')

# count chunks first (another pass cheaper than buffering)
def scan_chunks(path, total):
    chunks = 0
    with open(path, 'rb') as f:
        block = 0
        zero_run = 0
        pending = 0
        while block < total:
            data = f.read(BLK)
            if len(data) < BLK:
                data = data + b'\0' * (BLK - len(data))
            if data == b'\0' * BLK:
                zero_run += 1
                if pending:
                    chunks += (pending + CHUNK_BLOCKS - 1) // CHUNK_BLOCKS
                    pending = 0
            else:
                if zero_run:
                    chunks += 1
                    zero_run = 0
                pending += 1
                if pending == CHUNK_BLOCKS:
                    chunks += 1
                    pending = 0
            block += 1
        if pending:
            chunks += (pending + CHUNK_BLOCKS - 1) // CHUNK_BLOCKS
        if zero_run:
            chunks += 1
    return chunks

chunks = scan_chunks(SRC, total_blocks)
print('chunks', chunks)

with open(SRC, 'rb') as fin, open(DST, 'wb') as fout:
    hdr = struct.pack('<IHHHHIIII', 0xED26FF3A, 1, 0, 28, 12, BLK, total_blocks, chunks, 0)
    fout.write(hdr)
    block = 0
    zeros = 0
    pending = bytearray()
    def flush_raw(buf):
        if not buf:
            return
        blocks = (len(buf) + BLK - 1) // BLK
        fout.write(struct.pack('<HHII', 0xCAC1, 0, 12 + len(buf), blocks))
        fout.write(buf)
    while block < total_blocks:
        data = fin.read(BLK)
        if len(data) < BLK:
            data = data + b'\0' * (BLK - len(data))
        if data == b'\0' * BLK:
            if pending:
                flush_raw(pending)
                pending = bytearray()
            zeros += 1
        else:
            if zeros:
                if zeros >= ZERO_RUN_MIN:
                    fout.write(struct.pack('<HHII', 0xCAC2, 0, 12, zeros))
                else:
                    fout.write(struct.pack('<HHII', 0xCAC1, 0, 12 + zeros * BLK, zeros))
                    fout.write(b'\0' * (zeros * BLK))
                zeros = 0
            pending += data
            if len(pending) >= CHUNK_BLOCKS * BLK:
                flush_raw(pending)
                pending = bytearray()
        block += 1
    if pending:
        flush_raw(pending)
    if zeros:
        if zeros >= ZERO_RUN_MIN:
            fout.write(struct.pack('<HHII', 0xCAC2, 0, 12, zeros))
        else:
            fout.write(struct.pack('<HHII', 0xCAC1, 0, 12 + zeros * BLK, zeros))
            fout.write(b'\0' * (zeros * BLK))
print('wrote', os.path.getsize(DST), 'bytes')
PY
ls -l /mnt/c/cf/userdata.simg
echo "SPARSE_CONVERT_DONE"
