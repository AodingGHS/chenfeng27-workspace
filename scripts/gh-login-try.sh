#!/usr/bin/env bash
# Try the gh device flow without a TTY.
export LANG=C.UTF-8
cd "$HOME" || exit 1
printf '\n' | timeout 25 "$HOME/.local/bin/gh" auth login --hostname github.com --git-protocol https --web 2>&1 | head -25
echo "rc=$?"
