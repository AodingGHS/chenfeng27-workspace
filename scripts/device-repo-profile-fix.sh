#!/usr/bin/env bash
# Point both skeletons at the OS profile that actually exists in this UniXNU revision.
set -eu
W="/mnt/e/新建文件夹 (2)"
OUT="$W/device-repos"
for d in UniXNU-chenfeng27 UniXNU-chenfeng27-probe; do
  f="$OUT/$d/board.toml"
  python3 - "$f" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
t = t.replace('"os_profile" = "ios-27.0.1-24A446"',
              '"os_profile" = "ipados-27.0.1-24A446"')
t = t.replace('"config_fragments" = ["arch:configs/common.config", "os:configs/ios.config"]',
              '"config_fragments" = ["arch:configs/common.config", "os:configs/ipados.config"]')
p.write_text(t)
print('patched', p)
PY
  python3 - "$OUT/$d/README.md" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
note = '''
## 关于 OS profile 名称

本 UniXNU 修订只有 `ipados-27.0.1-24A446`（XNU 同为 12377.121.6），没有独立的 iOS profile，
因此骨架暂时复用 iPadOS 27 profile 作为架构/OS 参考。iPhone 目标身份（iPhone17,1 / d93ap /
24A446 / arm64e）记录在 `ios27/target.toml` 与 `ios27/REPORT-20261213.md`，不因复用 profile 而改变。
'''
if '关于 OS profile 名称' not in t:
    p.write_text(t.rstrip('\n') + '\n' + note, encoding='utf-8')
    print('readme noted', p)
PY
done
echo "=== board.toml of the probe ==="
sed -n '1,20p' "$OUT/UniXNU-chenfeng27-probe/board.toml"
echo "PROFILE_FIX_DONE"
