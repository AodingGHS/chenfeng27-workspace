#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/drop-early-init.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

cd "$HOME/UniXNU" || exit 1
echo "== how early_security_init is passed =="
grep -rn "early_security_init\|early-security-init" scripts/unixnu/*.py | head -10
echo
echo "== drop it in board.toml =="
python3 - "$HOME/UniXNU-chenfeng/board.toml" <<'PYEOF'
import sys
p = sys.argv[1]
s = open(p, encoding="utf-8").read()
out = []
for line in s.splitlines(keepends=True):
    if line.startswith("early_security_init ="):
        out.append('# early_security_init dropped for the first boot: its pinned address is\n'
                   '# inside peridot\'s kernelcache layout and the prelink step rejects it here.\n')
    else:
        out.append(line)
open(p, "w", encoding="utf-8", newline="\n").write("".join(out))
print("early_security_init removed" if s != "".join(out) else "not present")
PYEOF
sed -n '/^\[kernel.prelink\]/,/^\[firmware\]/p' "$HOME/UniXNU-chenfeng/board.toml"

export PATH="/opt/unixnu-linux/bin:$PATH"
export UNIXNU_TOOLCHAIN=/opt/unixnu-linux
GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"
echo "== rebuild $(date) =="
./unixnu build kernel -D "$HOME/UniXNU-chenfeng" --local-drivers "$HOME/chenfeng-local/drivers" -j 16 2>&1 | tail -20
echo "KERNEL_RC=${PIPESTATUS[0]}"
ls -l "$HOME/UniXNU/out/chenfeng/kernel/" 2>/dev/null
echo "DROP_EARLY_DONE $(date)"
