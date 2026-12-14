#!/usr/bin/env bash
set -eu
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/copy-verify-loader.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
DIR="$W/device-repos/UniXNU-chenfeng27/scripts/verify-loader"
mkdir -p "$DIR"
cp -f "$W/ios27/loader_header_host.cpp" "$DIR/loader_header_host.cpp"
cp -f "$W/chenfeng-handoff/DarwinBootPkg/Driver/DarwinBoot.c" "$DIR/DarwinBoot.c"
chmod +x "$DIR/run.sh"
ls -l "$DIR"
echo
echo "=== local smoke test against the legacy kernel.macho (g++, Linux) ==="
cd "$DIR"
CXX=g++ ./run.sh "$W/build-logs/run/kernel.macho" "$W/build-logs/verify-loader-smoke.log" 2>&1 | tail -25
echo "exit=$?"
echo "COPY_VERIFY_LOADER_DONE"
