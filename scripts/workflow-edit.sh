#!/usr/bin/env bash
set -eu
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/workflow-edit.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
F="$HOME/UniXNU-fork/.github/workflows/macos.yml"

python3 - "$F" <<'PY'
import sys
p = sys.argv[1]
t = open(p).read()
anchor = "      - name: Build userdata\n"
assert anchor in t, "anchor not found"
step = (
    "      - name: Verify the loader layout\n"
    "        id: verify-loader\n"
    "        if: always() && steps.kernel.outcome == 'success'\n"
    "        env:\n"
    "          WORK: ${{ steps.check.outputs.work }}\n"
    "        run: |\n"
    "          KERNEL=\"$WORK/kernel/kernel.macho\"\n"
    "          if [ ! -f \"$KERNEL\" ]; then echo \"::error::kernel.macho not found at $KERNEL\"; exit 1; fi\n"
    "          mkdir -p \"$WORK/logs\"\n"
    "          bash device/scripts/verify-loader/run.sh \"$KERNEL\" \"$WORK/logs/loader-header-verify.log\"\n"
    "\n")
t = t.replace(anchor, step + anchor, 1)
open(p, "w").write(t)
print("inserted the verify-loader step before Build userdata")
PY

echo "=== verify the inserted step ==="
grep -n -A 12 'Verify the loader layout' "$F"
echo "WORKFLOW_EDIT_DONE"
