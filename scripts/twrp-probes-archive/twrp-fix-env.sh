#!/usr/bin/env bash
# Root-side fixes for the TWRP build: AOSP 14 scripts invoke `python`.
set -u
apt-get install -y -qq python-is-python3 >/dev/null 2>&1 || true
if [ ! -e /usr/local/bin/python ]; then
  ln -s "$(command -v python3)" /usr/local/bin/python
fi
echo -n "python  -> "; python --version 2>&1
echo -n "python3 -> "; python3 --version 2>&1
