#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/chenfeng-seal.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

FEED="$HOME/UniXNU/out/feeds/corecrypto-2023-5ef10490"
echo "== revert the feed patch so the crypto reference stays immutable =="
cd "$FEED" && git checkout -- corecrypto_kext/corecrypto_kext.c 2>/dev/null && echo "reverted" || echo "checkout failed"
grep -c "CHENFENG_BRINGUP" "$FEED/corecrypto_kext/corecrypto_kext.c" 2>/dev/null || true

export PATH="/opt/unixnu-linux/bin:$PATH"
export UNIXNU_TOOLCHAIN=/opt/unixnu-linux
export UNIXNU_UEFI="$HOME/mu-silicium"
GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"
cd "$HOME/UniXNU" || exit 1
echo "=== build (source crypto) $(date) ==="
./unixnu build kernel -D "$HOME/UniXNU-chenfeng" --local-drivers "$HOME/chenfeng-local/drivers" -j 16 > /tmp/chenfeng-seal.log 2>&1
echo "rc=$?"
tail -6 /tmp/chenfeng-seal.log
K="$HOME/UniXNU/out/chenfeng/kernel/kernel.macho"
ls -l "$K" 2>/dev/null

if [ -f "$K" ]; then
  echo "=== seal the POST HMAC $(date) ==="
  cd "$HOME/UniXNU/out/chenfeng/tree" || exit 1
  read -r -a KARGS <<< "$(python3 - <<'PY'
import tomllib, pathlib
b = tomllib.loads(pathlib.Path.home().joinpath('UniXNU-chenfeng/board.toml').read_text())
print(' '.join(b['payload']['kernel_args']))
PY
)"
  python3 "$HOME/UniXNU/out/chenfeng/tree/scripts/seal-source-crypto-kernel.py" "$K" --kernel-args "${KARGS[*]}" 2>&1 | tail -6
  echo "seal rc=$?"
fi
echo "CHENFENG_SEAL_DONE $(date)"
