#!/usr/bin/env bash
set -u
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
cd "$W"
LOG="$W/build-logs/push/commit-push.log"
exec >"$LOG" 2>&1
echo "push at $(date -Iseconds)"
echo
echo "=== final staged summary ==="
git diff --cached --stat 2>/dev/null | tail -3
echo
git -c user.name="AodingGHS" -c user.email="aoding@users.noreply.github.com" commit -m "p0-6a1: bounded key drain + page telemetry; flush P0-4..P0-6A session work

- P0-4/P0-5: pre-menu GOP diagnostic page (driver trace protocol + config
  trace), device sample that pinned the first failing stage to the filesystem.
- P0-6/P0-6A: ABI/layout analysis (v1 376 B, v2 400 B, insertion at offset 352),
  module extraction from the final images (FV/LZMA/FFS), diag2 baseline
  reproduction that is bit-identical to the extracted modules, and a
  visibility-control image (BUILD 60601, 20 lines, >=10 s hold).
- P0-6A1: key drain bounded at 32 reads, blocked-until-no-key policy,
  mode/drain/cap telemetry on the existing BUILD line, exit reason logged,
  BUILD 60602 image; page host tests 26/26 and formatter 15/15.
- diagnostics/p08: staged P0-8 menu diagnostic files.
- scripts/, build-logs/: session scripts and logs for P0-1..P0-8.
- .gitignore: host-side test binaries and generated dist bundles excluded.
- logs: device serial redacted." 2>&1 | tail -5
echo "commit rc=$?"
echo
echo "=== push ==="
timeout 180 git push origin main 2>&1 | tail -8
echo "push rc=$?"
echo
echo "=== post state ==="
git log --oneline -2
git status --short 2>/dev/null | head -5
echo "remaining changes: $(git status --porcelain 2>/dev/null | wc -l)"
echo "PUSH_DONE"
