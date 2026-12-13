#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/gop-full.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

cd "$HOME/UniXNU" || exit 1
echo "===== full components.toml entry for GopFramebuffer ====="
python3 - <<'EOF'
import tomllib, json
data = tomllib.load(open("components.toml", "rb"))
for c in data.get("component", []):
    if c.get("id") in ("GopFramebuffer", "NativeMobileDisplay", "NativeLegacyDisplay"):
        print(json.dumps(c, indent=2, ensure_ascii=False))
EOF
echo
echo "===== GopFramebuffer/AGENTS.md (build notes) ====="
sed -n '1,60p' drivers/GopFramebuffer/AGENTS.md 2>/dev/null
echo
echo "===== build-arm-driver.py source/output mapping ====="
grep -n "NativeMobileDisplay\|GopFramebuffer\|NativeLegacyDisplay\|OUTPUTS\|out =" out/chenfeng/tree/scripts/build-arm-driver.py | head -25
echo "GOP_FULL_DONE"
