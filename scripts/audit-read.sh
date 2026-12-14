#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/audit-read.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1

echo "=== feeds.toml (chenfeng27) ==="
grep -n 'commit\|git\|sm8635\|name' "$W/device-repos/UniXNU-chenfeng27/feeds.toml"
echo
echo "=== sm8635-common patches/xnu-12377/series ==="
cat "$W/device-repos/UniXNU-sm8635-common/patches/xnu-12377/series"
echo
echo "=== sm8635-common patches/xnu/series ==="
cat "$W/device-repos/UniXNU-sm8635-common/patches/xnu/series"
echo
echo "=== patch dir contents ==="
ls -l "$W/device-repos/UniXNU-sm8635-common/patches/xnu/" "$W/device-repos/UniXNU-sm8635-common/patches/xnu-12377/"
echo
echo "=== board.toml patch_series ==="
grep -n 'patch_series\|soc:\|os:\|arch:\|device:' "$W/device-repos/UniXNU-chenfeng27/board.toml"
echo
echo "=== chenfeng27.dts (memory?) ==="
cat "$W/device-repos/UniXNU-chenfeng27/dts/chenfeng27.dts"
echo "AUDIT_READ_DONE"
