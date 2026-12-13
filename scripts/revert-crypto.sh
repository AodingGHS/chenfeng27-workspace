#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/revert-crypto.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

DEV="$HOME/UniXNU-chenfeng"
python3 - "$DEV" <<'PYEOF'
import pathlib, sys
dev = pathlib.Path(sys.argv[1])
f = dev / "configs/chenfeng_defconfig"
s = f.read_text(encoding="utf-8")
s = s.replace("# CONFIG_XNU_SOURCE_CORECRYPTO14 is not set", "CONFIG_XNU_SOURCE_CORECRYPTO14=y")
f.write_text(s, encoding="utf-8")
b = dev / "board.toml"
t = b.read_text(encoding="utf-8")
if "build-corecrypto-14.py" not in t:
    t = t.replace('  "build-libpthread-kernel.py",',
                  '  "build-libpthread-kernel.py",\n  "build-corecrypto-14.py",\n  "build-corecrypto-14.py --namespace",')
    b.write_text(t, encoding="utf-8", newline="\n")
print("corecrypto restored")
PYEOF
sed -n '/^\[kernel\]/,/^\[kernel.prelink\]/p' "$DEV/board.toml" | head -18
grep -n "CORECRYPTO" "$DEV/configs/chenfeng_defconfig"

echo "== how corecrypto registers its function table =="
grep -rn "register_crypto_functions" "$HOME/UniXNU/out/chenfeng/tree/scripts/build-corecrypto-14.py" 2>/dev/null | head -5
grep -rn "register_crypto" "$HOME/UniXNU/scripts/build-corecrypto-14.py" 2>/dev/null | head -5
echo "REVERT_CRYPTO_DONE"
