#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/status-103.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
python3 - <<'PY'
import pathlib
w = pathlib.Path('/mnt/e/新建文件夹 (2)')
status = w / 'STATUS.md'
add = """
## 103. UFS 诊断镜像全集（2026-12-11 03:37）

全部基于 **SM8550 版驱动** 与同一个内核（`0c0b63968ebc8a045e898ef1…`），只是启动参数不同：

| 镜像 | sha256（前 24）| 参数 | 用途 |
|---|---|---|---|
| `vendor_boot-chenfeng-ipad-ufsprobe2.img` | `9a53cca2ab0c2bd1adbc7456` | `native-ufs-probe=2` | `inspect()`：读 GCC 的 GDSCR/AXI/AHB 门控 + 控制器 ID/CAP/VER（不写）|
| `vendor_boot-chenfeng-ipad-ufsprobe6.img` | `806d853c7c04fe7174952a42` | `native-ufs-probe=6` | 固件/LUN 列表 |
| `vendor_boot-chenfeng-ipad-ufsprobe7.img` | `5af5681ea72f4b9987d6e88d` | `native-ufs-probe=7` | SMMU 检查 |
| `vendor_boot-chenfeng-ipad-ufsprobe10.img` | `57f0225234a75efee08afcfc` | `native-ufs-probe=10` | bring-up + userdata GPT + 首块 |
| `vendor_boot-chenfeng-ipad-ufsprobe11.img` | `ad2886fa87bd616288bab1d3` | `native-ufs-probe=11` | 根窗口 + GPT 签名 |
| `vendor_boot-chenfeng-ipad-ufsroot1.img` | `9e98ab526e334ff018743466` | `pmgr=2 native-ufs-root=1` | 真正发布根卷 |
| `vendor_boot-chenfeng-ipad-ufs-sheng.img` | `768325ddcdbe84bf645731b6` | 无 | 干净版（只匹配）|

推荐顺序：`probe2`（看门控）→ `probe10`（看存储）→ `probe11`（看窗口）→ `root1`（发布）。

每个都是：

```bash
fastboot flash vendor_boot "E:\\新建文件夹 (2)\\out\\vendor_boot-chenfeng-ipad-<name>.img"
fastboot boot "E:\\新建文件夹 (2)\\out\\Mu-chenfeng-crumb2.img"
```
"""
text = status.read_text(encoding='utf-8')
if '## 103. UFS 诊断镜像全集' not in text:
    status.write_text(text.rstrip('\n') + '\n' + add, encoding='utf-8')
    print('appended section 103')
else:
    print('already present')
PY
echo "STATUS_103_DONE"
