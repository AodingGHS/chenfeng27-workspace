#!/usr/bin/env bash
# P0-2: diff the two DarwinBoot.c versions and check the ChenfengMap addition.
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
O="$W/build-logs/p0-2"
exec >"$O/darwinboot-diff.log" 2>&1
H="$HOME/UniXNU/drivers/DarwinBoot/DarwinBootPkg"
C="$W/chenfeng-handoff/DarwinBootPkg"
echo "diff time: $(date -Iseconds)"
echo
echo "=== file sizes ==="
ls -l "$H/Driver/DarwinBoot.c" "$C/Driver/DarwinBoot.c" "$H/Driver/DarwinBoot.inf" "$C/Driver/DarwinBoot.inf" 2>/dev/null
echo
echo "=== diff DarwinBoot.c (unified, first 120 lines) ==="
diff -u "$H/Driver/DarwinBoot.c" "$C/Driver/DarwinBoot.c" 2>/dev/null | head -120
echo
echo "=== diff DarwinBoot.inf ==="
diff -u "$H/Driver/DarwinBoot.inf" "$C/Driver/DarwinBoot.inf" 2>/dev/null | head -40
echo
echo "=== ChenfengMap.h (only in the workspace copy) ==="
head -40 "$C/Driver/ChenfengMap.h" 2>/dev/null
echo
echo "=== does the workspace copy reference ChenfengMap.h? ==="
grep -n 'ChenfengMap' "$C/Driver/DarwinBoot.c" "$C/Driver/DarwinBoot.inf" 2>/dev/null | head -5
echo
echo "=== the historical diag CpuDeadLoop patch still present in the workspace copy? ==="
grep -n 'CpuDeadLoop\|boot refused' "$C/Driver/DarwinBoot.c" 2>/dev/null | head -5
grep -n 'CpuDeadLoop\|boot refused' "$H/Driver/DarwinBoot.c" 2>/dev/null | head -5
echo "DARWINBOOT_DIFF_DONE"
