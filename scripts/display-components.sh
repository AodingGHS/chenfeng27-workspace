#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/display-components.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

cd "$HOME/UniXNU" || exit 1
echo "== display / console related components =="
python3 - <<'EOF'
import tomllib
data = tomllib.load(open("components.toml", "rb"))
comps = data.get("component", [])
want = ("GopFramebuffer", "NativeGopFramebuffer", "NativeLegacyDisplay", "NativeMobileDisplay",
        "BootProgress", "NativeOfflineGpu", "RamBlock", "NativeRamBlock")
for c in comps:
    cid = c.get("id", "")
    if any(w.lower() in cid.lower() for w in ("gop", "display", "bootprogress", "framebuffer")):
        print(f"{cid:26} build={c.get('build')} stage={c.get('build_stage')} config={c.get('config')} deps={c.get('dependencies')}")
EOF
echo
echo "== drivers available =="
ls "$HOME/UniXNU/drivers" | sort
echo
echo "== what xnu drivers exist for display =="
ls "$HOME/UniXNU/out/chenfeng/tree/.cache/xnu-work/pexpert/arm64" 2>/dev/null | head
echo "DISPLAY_COMPONENTS_DONE"
