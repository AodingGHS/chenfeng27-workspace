#!/usr/bin/env bash
OUT="/mnt/e/新建文件夹 (2)/build-logs/probe.txt"
{
  cd "$HOME/twrp12/.repo/manifests" 2>/dev/null || exit 0
  echo "time: $(date -Is)"
  echo "--- manifest.xml ---"; cat ../manifest.xml 2>/dev/null | head -10
  echo "--- includes in twrp-default.xml ---"; grep -n 'include' twrp-default.xml | head -5
  echo "--- include in default.xml tail ---"; tail -3 default.xml
  echo "--- project counts ---"
  for f in *.xml; do echo "$f: $(grep -c '<project' "$f")"; done
  echo "--- remove-minimal head ---"; head -5 remove-minimal.xml
  echo "--- fetched objects ---"; ls "$HOME/twrp12/.repo/project-objects" 2>/dev/null | wc -l
} > "$OUT" 2>&1
