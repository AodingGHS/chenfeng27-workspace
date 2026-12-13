#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/transferpoll.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
cat "$HOME/chenfeng-local/drivers/NativeUfs/TransferPoll.h"
