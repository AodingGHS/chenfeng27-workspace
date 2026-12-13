#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/verify3.log"
mkdir -p "$(dirname "$LOG")"
exec > >(tee "$LOG") 2>&1

cd "$HOME/mu-silicium" || exit 1
. .venv/bin/activate

echo "== strings in uncompressed FVMAIN.Fv =="
python3 - <<'EOF'
p = "Build/chenfengPkg/RELEASE_CLANGPDB/FV/FVMAIN.Fv"
fd = open(p, "rb").read()
print("FVMAIN.Fv size", len(fd))
for s in ("Xiaomi Civi 4 Pro", "chenfeng", "Civi_4_Pro_chenfeng", "peridot", "Poco F6"):
    print(f"{s:24} utf16={fd.count(s.encode('utf-16-le')):4}  ascii={fd.count(s.encode()):4}")
EOF

echo "== PCD lines in BUILD_REPORT.TXT =="
grep -n "FrameBuffer\|SmbiosSystem" Build/chenfengPkg/RELEASE_CLANGPDB/BUILD_REPORT.TXT | head -12

echo "== module list mentions =="
grep -c "^Module" Build/chenfengPkg/RELEASE_CLANGPDB/BUILD_REPORT.TXT 2>/dev/null
echo "VERIFY3_DONE"
