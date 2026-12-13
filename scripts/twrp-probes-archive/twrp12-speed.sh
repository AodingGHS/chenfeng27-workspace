#!/usr/bin/env bash
OUT="/mnt/e/新建文件夹 (2)/build-logs/probe.txt"
{
  echo "time: $(date -Is)"
  echo "--- speed test: codeload direct (20s cap) ---"
  timeout 20 curl -sL -o /dev/null -w 'direct %{speed_download} B/s  http=%{http_code}\n' \
    https://codeload.github.com/TeamWin/android_external_icu/zip/refs/heads/android-12.1 || echo "direct fail"
  echo "--- speed test: gh-proxy (20s cap) ---"
  timeout 20 curl -sL -o /dev/null -w 'proxy  %{speed_download} B/s  http=%{http_code}\n' \
    https://gh-proxy.com/https://github.com/TeamWin/android_external_icu/archive/refs/heads/android-12.1.tar.gz || echo "proxy fail"
  echo "--- windows git? ---"
  ls /mnt/c/Program\ Files/Git/cmd/git.exe 2>/dev/null || echo "(no windows git)"
} > "$OUT" 2>&1
