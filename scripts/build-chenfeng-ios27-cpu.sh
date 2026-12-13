#!/usr/bin/env bash
set -e
export IOS27_PROBE=1
exec bash "$(dirname "$0")/build-chenfeng-handoff-uefi.sh"
