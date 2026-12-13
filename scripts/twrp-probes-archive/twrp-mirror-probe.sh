#!/usr/bin/env bash
# Stop a stalled repo sync, then probe GitHub mirrors with a small repo.
OUT="/mnt/e/新建文件夹 (2)/build-logs/probe.txt"
{
  echo "time: $(date -Is)"
  pkill -f 'repo sync' 2>/dev/null
  pkill -f 'git fetch' 2>/dev/null
  pkill -f 'git-remote-https' 2>/dev/null
  sleep 2
  echo "remaining git procs: $(pgrep -c git 2>/dev/null || echo 0)"
  echo "--- mirror tests (30s each, small repo) ---"
  for base in \
    "https://github.com" \
    "https://ghproxy.net/https://github.com" \
    "https://gitclone.com/github.com" \
    "https://kkgithub.com" \
    "https://ghfast.top/https://github.com" \
    "https://github.moeyy.xyz/https://github.com" ; do
    t0=$(date +%s)
    if timeout 30 git ls-remote "${base}/minimal-manifest-twrp/platform_manifest_twrp_aosp" >/dev/null 2>&1; then
      echo "OK   ${base}  ($(( $(date +%s) - t0 ))s)"
    else
      echo "FAIL ${base}  ($(( $(date +%s) - t0 ))s)"
    fi
  done
} > "$OUT" 2>&1
