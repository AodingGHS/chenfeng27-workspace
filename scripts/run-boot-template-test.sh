#!/usr/bin/env bash
export LANG=C.UTF-8
cd "$HOME/UniXNU" || exit 1
echo "python: $(python3 --version 2>&1)"
echo "=== run the upstream self test ==="
python3 scripts/unixnu/test_boot_template.py 2>&1 | tail -20
echo "local rc=$?"
