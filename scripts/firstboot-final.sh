#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/firstboot-final.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
cd "$W"
echo "=== final artifacts ==="
ls -l out/vendor_boot-chenfeng27-firstboot.img out/firstboot/kernel.macho out/SILICIUM_UEFI.fd 2>/dev/null
echo
echo "=== sha256 ==="
sha256sum out/vendor_boot-chenfeng27-firstboot.img out/firstboot/kernel.macho out/SILICIUM_UEFI.fd out/Mu-chenfeng-memory-review3.img 2>/dev/null
echo
echo "=== kernel.macho identity vs the private run log ==="
python3 - <<'PY'
import hashlib, re
from pathlib import Path
W = Path('/mnt/e/新建文件夹 (2)')
k = (W/'out/firstboot/kernel.macho').read_bytes()
log = (W/'build-logs/ci-private/artifacts/unixnu-chenfeng27-logs-1/loader-header-verify.log').read_text()
print('local bytes :', len(k))
print('local sha256:', hashlib.sha256(k).hexdigest())
print('log size    :', re.search(r'size:\s+(\d+)', log).group(1))
print('log sha256  :', re.search(r'sha256:\s*([0-9a-f]{64})', log).group(1))
PY
echo
echo "=== public repo unchanged? ==="
git -C "$HOME/UniXNU-fork" ls-remote origin refs/heads/main | cut -f1
echo
echo "=== private artifacts deleted? ==="
GW=$(ip route | awk '/^default/ {print $3; exit}')
HTTPS_PROXY="http://$GW:7890" "$HOME/.local/bin/gh" api "repos/AodingGHS/UniXNU-private-build/actions/runs/49175241607/artifacts" --jq '.artifacts | length' 2>&1
echo "FIRSTBOOT_FINAL_DONE"
