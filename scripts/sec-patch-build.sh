#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/sec-patch-build.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

W="/mnt/e/新建文件夹 (2)"
cd "$HOME/mu-silicium" || exit 1

echo "== 1. apply the SEC entry-arg handoff =="
python3 "$W/scripts/add-sec-entryarg.py" "$HOME/mu-silicium" "$HOME/uefi-sheng"
echo "rc=$?"

echo "== 2. shorten the diag stall to 15 s =="
python3 - <<'EOF'
p = "Platforms/Xiaomi/chenfengPkg/Diag/ChenfengDiagDxe.c"
s = open(p, encoding="utf-8").read()
s = s.replace("gBS->Stall (90 * 1000000);", "gBS->Stall (15 * 1000000);")
s = s.replace("This screen holds 90 s", "This screen holds 15 s")
open(p, "w", encoding="utf-8", newline="\n").write(s)
print("stall shortened")
EOF

echo "== 3. rebuild =="
. .venv/bin/activate
python3 build_uefi.py -d chenfeng 2>&1 | tail -15
echo "rc=${PIPESTATUS[0]}"
ls -l Mu-chenfeng.img 2>&1

echo "== 4. HOB GUID inside the FD (proves SEC publishes it) =="
python3 - <<'EOF'
import pathlib
fd = pathlib.Path("Build/chenfengPkg/RELEASE_CLANGPDB/FV/SILICIUM_UEFI.fd")
if fd.is_file():
    b = fd.read_bytes()
    g = bytes.fromhex("e682eeda9080724ebfb978c13cd4e359")
    print("FD size", len(b), "GUID occurrences", b.count(g), "offset", hex(b.find(g)))
    fv = pathlib.Path("Build/chenfengPkg/RELEASE_CLANGPDB/FV/FVMAIN.Fv").read_bytes()
    print("FVMAIN GUID occurrences", fv.count(g))
EOF

cp Mu-chenfeng.img "$W/out/Mu-chenfeng-payload.img" 2>/dev/null
cp Build/chenfengPkg/RELEASE_CLANGPDB/FV/SILICIUM_UEFI.fd "$W/out/SILICIUM_UEFI.fd" 2>/dev/null
ls -l "$W/out/Mu-chenfeng-payload.img"
echo "SEC_PATCH_BUILD_DONE"
