#!/usr/bin/env bash
# P0-6A1: derive a new staging copy from the P0-6A tree (preserve the 60601 tree).
set -eu
export LANG=C.UTF-8
S=/home/sx/chenfeng-local/p06a.work
N=/home/sx/chenfeng-local/p06a1.work
rm -rf "$N"
mkdir -p "$N/mu" "$N/drivers/DarwinBoot"
echo "new staging: $N"
tar -C "$S" -cf - package | tar -C "$N" -xf -
tar -C "$S/drivers" -cf - DarwinBoot | tar -C "$N/drivers" -xf -
tar -C "$S/mu" --exclude=./Build --exclude=./Conf/.cache -cf - . | tar -C "$N/mu" -xf -
echo "$N" > /home/sx/chenfeng-local/p06a1.work.path
du -sh "$N" 2>/dev/null
echo "STAGING_P06A1_DONE $N"
