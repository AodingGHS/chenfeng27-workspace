#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/components.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

cd "$HOME/UniXNU" || exit 1
echo "== component ids and their defconfig switches =="
python3 - <<'EOF'
import tomllib
data = tomllib.load(open("components.toml", "rb"))
comps = data.get("component", data.get("components", []))
want = {"ArmDTPlatform", "ArmCpu", "NativeAES", "NativeUfs", "NativeVirtioBlock", "NativeRamBlock",
        "NativeAdreno", "NativeLegacyDisplay", "XnuPrelink", "DarwinBoot", "BootProgress"}
for c in comps:
    if c.get("id") in want:
        print(f"{c.get('id'):24} config={c.get('config')} build={c.get('build')} stage={c.get('build_stage')} deps={c.get('dependencies')}")
EOF
echo "COMPONENTS_DONE"
