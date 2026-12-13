#!/usr/bin/env bash
set -euo pipefail
work="$(cd "$(dirname "$0")/.." && pwd)"
export UFS_SRC="$work/chenfeng-m1/NativeUfs"
export UFS_OUT="$work/build-logs/chenfeng-m1b"
mkdir -p "$UFS_OUT"
cd "$HOME/UniXNU/out/chenfeng/tree"
python3 - <<'PY' >"$UFS_OUT/arm64.log" 2>&1
import json, os, pathlib, subprocess
out=pathlib.Path(os.environ["UFS_OUT"])
argv=json.loads(pathlib.Path("build/native-ufs/compile-command.json").read_text())
src=pathlib.Path(os.environ["UFS_SRC"])/"NativeUfs.cpp"
assert len([v for v in argv if v.endswith("/NativeUfs.cpp")])==1
argv=[str(src) if v.endswith("/NativeUfs.cpp") else v for v in argv]
argv[argv.index("-o")+1]=str(out/"NativeUfs.o")
obj=pathlib.Path.cwd()/"build/xnu/ios-obj/DEVELOPMENT_ARM64_BCM2837"
argv.extend("-I"+str(obj/part/"DEVELOPMENT") for part in ("pexpert","osfmk","iokit"))
argv.append("-Wno-error=missing-designated-field-initializers")
subprocess.run(argv,check=True)
assert b"M1b %s wait=" in (out/"NativeUfs.o").read_bytes()
print("PASS ARM64 M1 object")
PY
bash "$work/scripts/check-chenfeng-boot-host.sh"
