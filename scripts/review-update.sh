#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/review-update.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
python3 - <<'PY'
import pathlib
w = pathlib.Path('/mnt/e/新建文件夹 (2)')
review = w / 'REVIEW.md'
text = review.read_text(encoding='utf-8')
add = """
## 5. 第二轮修复（复查后的功能性 bug）

| # | 位置 | 问题 | 修法 |
|---|---|---|---|
| F1 | `hostReachable()` | `if (!gHost.smmu) return false;` 使 `native-ufs-smmu-skip=1` 时**所有** DMA 都被判为不可达（`hostContiguous`/`hostSlotsUpgrade` 必失败），与"跳过 SMMU、沿用固件映射"的语义矛盾 | 新增 `gSmmuSkipped`：跳过后 `hostReachable` 返回 true；开关在 `hostBringUp` 最前面解析，DMA 分配阶段即可见 |
| F2 | `native-ufs-irqtest` | 用裸偏移 `kUcdOffset` 手工拼 UTRD，与驱动实际的槽位几何（`hostSlotGeometryRegionA`）可能不一致 | 改用 `ufsSlot(0)` 的 `utrd/ucd/ucdPhys`，与生产路径同源 |

编译验证：内核 `bc1de5ec06af1d20…`（pass1/pass2 均 rc=0）。

## 6. 最终对照与补丁

- 补丁序列（本地仓库 `~/chenfeng-local/review-ufs`）：
  - `b47768e` upstream：`UniXNU/ShengUfs 8f7ea0f2…`（35 个文件，原样）
  - `2dbcbb3` chenfeng：适配 + 诊断 + 全部修复
- 可复查补丁文件：**[chenfeng-ufs.patch](chenfeng-ufs.patch)**（246 行）
- 最终 diffstat：

```
 NativeUfs.cpp  | 103 +++++++++++++++++++++++++++++++++++++++++++++++++--------
 SmmuTakeover.h |  21 ++++++++----
 2 files changed, 105 insertions(+), 19 deletions(-)
```

其余 33 个文件与上游逐字节一致。
"""
if '## 5. 第二轮修复' not in text:
    review.write_text(text.rstrip('\n') + '\n' + add, encoding='utf-8')
    print('REVIEW.md extended')
else:
    print('already present')

status = w / 'STATUS.md'
s = status.read_text(encoding='utf-8')
add2 = """
## 119. 复查修复完成 + 补丁序列（2026-12-11 20:25）

- 第二轮修复 2 处功能性 bug：
  1. `hostReachable()` 在 `smmu-skip` 时否决所有 DMA（与设计矛盾）→ 加 `gSmmuSkipped`，跳过后视为可达，且开关提前到 `hostBringUp` 开头解析；
  2. `native-ufs-irqtest` 用裸偏移拼 UTRD → 改用 `ufsSlot(0)` 的生产几何。
- 编译验证：内核 `bc1de5ec06af1d20…`（pass1/pass2 rc=0）。
- 补丁序列：`~/chenfeng-local/review-ufs`（`b47768e` upstream → `2dbcbb3` chenfeng），导出为 **[chenfeng-ufs.patch](chenfeng-ufs.patch)**。
- 最终 diffstat：`NativeUfs.cpp` 103 行、`SmmuTakeover.h` 21 行；其余 33 个文件与上游逐字节一致。
"""
if '## 119. 复查修复完成' not in s:
    status.write_text(s.rstrip('\n') + '\n' + add2, encoding='utf-8')
    print('STATUS section 119 appended')
else:
    print('STATUS already has 119')
PY
ls -l "$W/REVIEW.md" "$W/chenfeng-ufs.patch"
echo "REVIEW_UPDATE_DONE"
