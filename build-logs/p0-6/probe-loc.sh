#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
O="$W/build-logs/p0-6"
S=/home/sx/chenfeng-local/p04diag
exec >"$O/probe-loc.log" 2>&1
echo "at $(date -Iseconds)"
F="$S/package/UniXNUPkg/Library/UniXNULib/Config.c"
grep -n 'UniXNUConfigDiagProbeFs' "$F"
echo "--- region 1575-1600"
sed -n '1575,1600p' "$F"
echo "--- region 1615-1640"
sed -n '1615,1640p' "$F"
echo "PROBE_LOC_DONE"
