#!/usr/bin/env bash
# A fileset boot replaces com.apple.kernel inside a kernel collection: the native executable must
# carry chained fixups and split-segment records, which XNU_KERNEL_CHAINED_FIXUPS enables.
set -eu
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/enable-chained-fixups.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
GW=$(ip route | awk '/^default/ {print $3; exit}')
export HTTP_PROXY="http://$GW:7890" HTTPS_PROXY="http://$GW:7890"
export http_proxy="$HTTP_PROXY" https_proxy="$HTTPS_PROXY"
export GIT_TERMINAL_PROMPT=0

for d in UniXNU-chenfeng27-probe UniXNU-chenfeng27; do
  cd "$W/device-repos/$d" || exit 1
  python3 - <<'PY'
import pathlib
p = pathlib.Path('configs/chenfeng27_defconfig')
t = p.read_text()
if 'CONFIG_XNU_KERNEL_CHAINED_FIXUPS' in t:
    print('already enabled'); raise SystemExit(0)
anchor = 'CONFIG_XNU_BUILD_ARCHIVES=y\n'
add = ('# A fileset boot replaces com.apple.kernel inside a kernel collection: the native executable\n'
       '# must carry chained fixups and split-segment records, or prelink rejects it with\n'
       '# "Native image has no split-segment relocation information".\n'
       'CONFIG_XNU_KERNEL_CHAINED_FIXUPS=y\n')
assert anchor in t
p.write_text(t.replace(anchor, anchor + add, 1))
print('CONFIG_XNU_KERNEL_CHAINED_FIXUPS=y added')
PY
  cat configs/chenfeng27_defconfig
  git add configs/chenfeng27_defconfig
  git commit -q -m "config: enable chained fixups and split-segment records for prelink"
  git push origin HEAD:main 2>&1 | tail -2
  echo "$d main: $(git ls-remote origin refs/heads/main | cut -f1)"
  echo
done
echo "ENABLE_CHAINED_FIXUPS_DONE"
