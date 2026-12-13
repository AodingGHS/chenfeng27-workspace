#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/early-security-2.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

DEV="$HOME/UniXNU-chenfeng"
python3 - "$DEV/board.toml" <<'PYEOF'
import sys
p = sys.argv[1]
s = open(p, encoding="utf-8").read()
line = 'early_security_init = "com.apple.driver.AppleMobileFileIntegrity=0xfffffff00570b798"'
if "early_security_init" in s and not s.split("early_security_init")[1].lstrip().startswith("="):
    pass
if line not in s:
    if "early_security_init = " in s:
        import re
        s = re.sub(r'early_security_init = "[^"]*"', line, s, count=1)
    else:
        # insert after the slide line inside [kernel.prelink]
        anchor = 'slide = "-0x1000000"'
        s = s.replace(anchor, anchor + "\n" + line, 1)
    open(p, "w", encoding="utf-8", newline="\n").write(s)
    print("early_security_init set")
else:
    print("already set")
PYEOF
sed -n '/^\[kernel.prelink\]/,/^\[firmware\]/p' "$DEV/board.toml" | head -12

export PATH="/opt/unixnu-linux/bin:$PATH"
export UNIXNU_TOOLCHAIN=/opt/unixnu-linux
export UNIXNU_UEFI="$HOME/mu-silicium"
GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"
cd "$HOME/UniXNU" || exit 1
echo "=== build 2: with early_security_init $(date) ==="
./unixnu build kernel -D "$DEV" --local-drivers "$HOME/chenfeng-local/drivers" -j 16 > /tmp/cf-es2.log 2>&1
echo "rc=$?"
grep -n -i "early\|error" /tmp/cf-es2.log | tail -5
tail -3 /tmp/cf-es2.log
python3 - <<'EOF'
import json, pathlib
p = pathlib.Path.home()/"UniXNU/out/chenfeng/kernel/kernel.json"
if p.is_file():
    r = json.loads(p.read_text())
    print("early_security_initializers:", r.get("early_security_initializers"))
EOF
echo "EARLY_SECURITY_2_DONE $(date)"
