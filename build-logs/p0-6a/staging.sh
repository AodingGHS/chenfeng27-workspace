#!/usr/bin/env bash
# P0-6A: create an independent staging copy (preserve p04diag as-is).
set -eu
export LANG=C.UTF-8
S=/home/sx/chenfeng-local/p04diag
N=/home/sx/chenfeng-local/p06a.work
if [ -e "$N" ]; then N=/home/sx/chenfeng-local/p06a.work.$$; fi
rm -rf "$N"
mkdir -p "$N/mu" "$N/drivers/DarwinBoot"
echo "new staging: $N"
tar -C "$S" -cf - package | tar -C "$N" -xf -
tar -C "$S/drivers" -cf - DarwinBoot | tar -C "$N/drivers" -xf -
tar -C "$S/mu" --exclude=./Build --exclude=./Conf/.cache -cf - . | tar -C "$N/mu" -xf -
echo "$N" > /home/sx/chenfeng-local/p06a.work.path
du -sh "$N" 2>/dev/null
echo "STAGING_P06A_DONE $N"
