#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/status-101-addendum.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
python3 - <<'PY'
import pathlib
w = pathlib.Path('/mnt/e/新建文件夹 (2)')
status = w / 'STATUS.md'
add = """
### 101.4 硬件描述符逐项对照（SM8550 驱动 vs chenfeng 真机 DTB）

| 资源 | 驱动（sheng/SM8550）| 真机 DTB | 结论 |
|---|---|---|---|
| UFS host | `0x1d84000` + `0x3000` | `ufshc@1d84000`：`1d84000 3000 …` | ✅ |
| UFS PHY | `0x1d80000` | `ufsphy_mem@1d80000`：`1d80000 2000` | ✅ |
| apps SMMU | `0x15000000` + `0x100000` | `apps-smmu@15000000`：`15000000 100000` + `151fe000 40`，`#iommu-cells = 2` | ✅ |
| UFS 的 SMMU stream | `0x60`（sheng 文档与驱动常量）| `ufshc` 的 `iommus = <0x129 0x60 0x0>` → stream **0x60**, mask 0 | ✅ |
| GCC | `0x100000`；GDSCR `0x77004`、AXI `0x77018`、AHB `0x77024` | 与 SM8550 一致（cliffs 的 GCC 布局同族）| ✅（待实测）|

也就是说：**控制器/PHY/SMMU/stream 四类关键描述符都与真机对得上**，剩下的唯一未知是**启动时 GCC 的 UFS 电源/时钟门是否开着**（`fastboot boot` 起内核时，ABL 刚读过 UFS，通常会保持供电）。

若 probe=10 报 `bring-up failed` 且 `why` 指向 GCC/时钟，就是我们下一步要补的：按 cliffs 的 gcc 值写 GDSCR/分支使能。
"""
text = status.read_text(encoding='utf-8')
if '101.4 硬件描述符逐项对照' not in text:
    status.write_text(text.rstrip('\n') + '\n' + add, encoding='utf-8')
    print('appended 101.4')
else:
    print('already present')
PY
echo "STATUS_101_ADDENDUM_DONE"
