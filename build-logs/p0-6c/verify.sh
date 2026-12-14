#!/bin/bash
set -eu
O=$(cd "$(dirname "$0")" && pwd)
cd "$O"
B=../p0-6a1
for f in page_host_test.c page-host-test.sh formatter-test.sh verify-image.sh; do
  sed 's/p0-6a1/p0-6c/g;s/p06a1.work/p06c.work/g;s/p06a1-visibility/p06c-volumes/g;s/60602/60603/g;s/P0-6A1/P0-6C/g' "$B/$f" > "$f"
done
sed -i '/^# and the ASCII/,$d' verify-image.sh
echo 'PY' >>verify-image.sh
echo 'cmp "$APP" "$O/extracted/UniXNU.efi"
cmp "$DRV" "$O/extracted/UniXNURamDiskDxe.efi"' >>verify-image.sh
bash verify-image.sh
cmp "$B/extracted/UniXNURamDiskDxe.efi" extracted/UniXNURamDiskDxe.efi
bash page-host-test.sh
bash formatter-test.sh
for f in page-host-test.log formatter-test.log; do tail -5 "$f"; grep -qx 'test rc=0' "$f"; done
sha256sum ../../out/Mu-chenfeng-p06{a1-visibility,c-volumes}.img extracted/*.efi source.diff > SHA256SUMS
cat SHA256SUMS
