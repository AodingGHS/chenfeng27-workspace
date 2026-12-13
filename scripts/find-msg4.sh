#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/find-msg4.log"
mkdir -p "$(dirname "$LOG")"
exec > >(tee "$LOG") 2>&1

cd "$HOME/mu-silicium" || exit 1
. .venv/bin/activate
python3 - <<'EOF'
import os, glob

needle = "Failed to find an operating system"
enc = [("ascii", needle.encode()), ("utf16le", needle.encode("utf-16-le"))]

def scan(path, label):
    try:
        data = open(path, "rb").read()
    except Exception:
        return
    for name, n in enc:
        if n in data:
            print(f"HIT [{name}] {label}")

fv = "Build/chenfengPkg/RELEASE_CLANGPDB/FV/FVMAIN.Fv"
scan(fv, fv)
scan("Build/chenfengPkg/RELEASE_CLANGPDB/FV/SILICIUM_UEFI.fd", "SILICIUM_UEFI.fd")

print("-- per-FFS module scan --")
for p in glob.glob("Build/chenfengPkg/RELEASE_CLANGPDB/FV/Ffs/*/*/*"):
    if os.path.isfile(p):
        scan(p, p)

print("-- source tree scan (Binaries included) --")
for root, dirs, files in os.walk("."):
    if root.startswith("./Build") or "openssl" in root:
        continue
    for fn in files:
        if fn.endswith((".efi", ".bin", ".efi")):
            scan(os.path.join(root, fn), os.path.join(root, fn))
EOF
echo "FIND4_DONE"
