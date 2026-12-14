#!/usr/bin/env bash
# P0-2 step 1: read-only sampling of the historical baseline set + locate its build records.
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
O="$W/build-logs/p0-2"
mkdir -p "$O"
exec >"$O/sample.log" 2>&1
echo "sample time: $(date -Iseconds)  tz=$(date +%Z)"
echo
sample() {
  local p="$1"
  if [ ! -e "$p" ]; then printf 'MISSING  %s\n' "$p"; return; fi
  local n h m
  n=$(stat -c%s "$p" 2>/dev/null) || { printf 'UNREADABLE %s\n' "$p"; return; }
  h=$(sha256sum "$p" 2>/dev/null | cut -d' ' -f1)
  m=$(stat -c%y "$p" 2>/dev/null)
  printf 'OK  %12s  %s  %s  %s\n' "$n" "$h" "$m" "$p"
}
sample "$W/out/Mu-chenfeng-diag.img"
sample "$W/out/vendor_boot-chenfeng.img"
sample "$W/out/chenfeng-payload.img"
echo
echo "=== historical build logs referencing these digests / files ==="
grep -rln 'Mu-chenfeng-diag\|vendor_boot-chenfeng\.img\|chenfeng-payload' "$W/build-logs" 2>/dev/null | grep -v '/p0-2/' | head -20
echo
echo "=== who produced fd4ee9f6 / ad4309b8 / 61b951f0 ? ==="
grep -rn 'fd4ee9f6\|ad4309b8\|61b951f0' "$W/build-logs" 2>/dev/null | grep -v '/p0-2/' | head -10
echo
echo "=== STATUS 11.5 / 12 section headers ==="
grep -n '^## 1[12]' "$W/STATUS.md" 2>/dev/null | head -10
echo
echo "=== photo index candidates (payload / menu photos) ==="
grep -rln 'CHENFENG-TEST\|PAYLOAD OK\|payload-ok' "$W/build-logs" "$W/STATUS.md" 2>/dev/null | grep -v '/p0-2/' | head -15
echo "SAMPLE_DONE"
