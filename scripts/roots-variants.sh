#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/roots-variants.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

DEV="$HOME/UniXNU-chenfeng"
export PATH="/opt/unixnu-linux/bin:$PATH"
export UNIXNU_TOOLCHAIN=/opt/unixnu-linux
GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"
cd "$HOME/UniXNU" || exit 1

try_roots() {
  local desc="$1"; shift
  python3 - "$DEV/board.toml" "$@" <<'PYEOF'
import sys
p, roots = sys.argv[1], sys.argv[2:]
s = open(p, encoding="utf-8").read()
start = s.index("roots = [")
end = s.index("]", start) + 1
block = "roots = [\n" + "".join(f'  "{r}",\n' for r in roots) + "]"
s = s[:start] + block + s[end:]
open(p, "w", encoding="utf-8", newline="\n").write(s)
print("roots ->", roots)
PYEOF
  echo "===== try: $desc ====="
  ./unixnu build kernel -D "$DEV" --local-drivers "$HOME/chenfeng-local/drivers" -j 16 2>&1 | tail -8
  echo "RC=${PIPESTATUS[0]}"
  ls -l "$HOME/UniXNU/out/chenfeng/kernel/kernel.macho" 2>/dev/null && return 0
  return 1
}

try_roots "apfs only" com.apple.filesystems.apfs && { echo FOUND_WITH_APFS; exit 0; }
try_roots "AppleARMPlatform only" com.apple.driver.AppleARMPlatform && { echo FOUND_WITH_ARM; exit 0; }
echo "ALL_VARIANTS_FAILED"
echo "ROOTS_VARIANTS_DONE"
