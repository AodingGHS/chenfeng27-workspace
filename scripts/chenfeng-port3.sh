#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/chenfeng-port3.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

DEV="$HOME/UniXNU-chenfeng"
cat > "$DEV/scripts/build-link-stubs.py" <<'PY'
#!/usr/bin/env python3
"""Archive the no-op probe hooks (LinkStubs.c) for the kernel link.

The qemu device keeps it in kits/qemu; a device repo keeps it in package/,
which the driver publishes as kits/<kit>. Accept either.
"""
from pathlib import Path
import subprocess

ROOT = Path(__file__).resolve().parents[1]
candidates = sorted(ROOT.glob('kits/*/LinkStubs.c')) + [ROOT / 'package/LinkStubs.c']
source = next((path for path in candidates if path.is_file()), None)
if source is None:
    raise SystemExit(f'LinkStubs.c not found; looked in {[str(p) for p in candidates]}')
out = ROOT / 'build/link-stubs'
out.mkdir(parents=True, exist_ok=True)
obj, archive = out / 'LinkStubs.o', out / 'libLinkStubs.a'
subprocess.run(['xcrun', '--sdk', 'iphoneos', 'clang', '-arch', 'arm64', '-mkernel', '-miphoneos-version-min=17.0',
                '-Os', '-Wall', '-Werror', '-c', source, '-o', obj], check=True)
archive.unlink(missing_ok=True)
subprocess.run(['xcrun', 'ar', 'rcs', archive, obj], check=True)
print(archive)
PY
echo "link stubs script rewritten"
echo "== does the chenfeng board publish a kit? =="
grep -n "kit" "$DEV/board.toml" | head -5

export PATH="/opt/unixnu-linux/bin:$PATH"
export UNIXNU_TOOLCHAIN=/opt/unixnu-linux
export UNIXNU_UEFI="$HOME/mu-silicium"
GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"
cd "$HOME/UniXNU" || exit 1
echo "=== build $(date) ==="
./unixnu build kernel -D "$DEV" --local-drivers "$HOME/chenfeng-local/drivers" -j 16 > /tmp/chenfeng-port3.log 2>&1
echo "rc=$?"
grep -n "referenced from\|symbol(s) not found\|failed\|error:" /tmp/chenfeng-port3.log | head -20
tail -8 /tmp/chenfeng-port3.log
ls -l "$HOME/UniXNU/out/chenfeng/kernel/kernel.macho" 2>/dev/null
echo "CHENFENG_PORT3_DONE $(date)"
