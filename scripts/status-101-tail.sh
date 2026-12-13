#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/status-101-tail.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
python3 - <<'PY'
import pathlib
w = pathlib.Path('/mnt/e/新建文件夹 (2)')
status = w / 'STATUS.md'
add = """
### 101.5 本轮产物（SM8550 驱动）

| 文件 | sha256 | 说明 |
|---|---|---|
| `out/vendor_boot-chenfeng-ipad-ufsprobe10.img` | `38789feb8661e7bea03c0f1a…` | `native-ufs-probe=10`，控制器/存储只读检查 |
| `out/vendor_boot-chenfeng-ipad-ufs-sheng.img` | `768325ddcdbe84bf645731b6…` | 干净版（无 probe 参数），驱动只匹配不动控制器 |

两者共用内核 `0c0b63968ebc8a045e898ef1…`（含 SM8550 版 `NativeUfs`）。
"""
text = status.read_text(encoding='utf-8')
if '101.5 本轮产物（SM8550 驱动）' not in text:
    status.write_text(text.rstrip('\n') + '\n' + add, encoding='utf-8')
    print('appended 101.5')
else:
    print('already present')
PY
echo "STATUS_101_TAIL_DONE"
