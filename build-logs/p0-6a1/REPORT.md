# P0-6A1 · 限制清键循环 + 页面遥测（BUILD 60602 对照镜像）

**时间**：2026-12-14 08:45–08:52（CST）
**约束**：仅离线；未连接手机、未 fastboot、未上传、未改 vendor_boot/内核/FAT。BUILD 60601 与 diag2–diag5 全部保留。真机未验证，上机另行授权。

---

## 0. 结论速览

| 项 | 结果 |
|---|---|
| 清键循环 | **有界**：`UNIXNU_DIAG_DRAIN_MAX = 32` 次读取上限，进入页面与 10 s 边界两处都受限 |
| 上限后行为 | 不再等待清键，**照常绘制**；必须先观察到一次「无键」才接受新按键 |
| 页面可见 | 首帧立即绘制；最少 10 s 强制停留；**120 s 后无条件回手动菜单**（无自动启动） |
| 遥测显示 | 原有 20 行不变，`BUILD` 行显示 **模式(G/T) + 清键计数 + 上限标志(`!`)** |
| 退出原因 | `UniXNULog` 记录 `exit=1`（倒计时）/`exit=2`（按键） |
| 结构体 | **v1 不变（376 B）**，跨模块接口零改动；配置扫描不变 |
| 新镜像 | `out/Mu-chenfeng-p06a1-visibility.img`，1,159,168 B，sha256 `18de7f7f…`，BUILD **60602** |
| 主机测试 | 页面 **26/26 PASS**（外部 timeout 120 s 保护）、格式化器 **15/15 PASS** |
| UTF-16LE 误报 | 已确认并修正：`CONTINUE TO MENU IN` 在提取 EFI 的 UTF-16LE 偏移 **99680** |

---

## 1. 改动（相对 P0-6A，共 3 文件，见 `source.diff`）

1. `UniXNURamDiskDxe.c` / `DiagRender.c`：构建标识 `60601` → `60602`。
2. `Ui.c` 页面函数：
   - `DiagDrainKeys()` 改为**有界**，返回清除数量，达上限时置 `mDiagDrainCapped` 并进入 `mDiagDrainBlocked`；
   - 新增 `DiagPollBlocked()`：阻塞期间只消费不响应，直到 `ReadKeyStroke` 返回一次「无键」才解除；
   - 新增 `DiagBuildLine()` / `DiagFormatBuildLine()`：在原 `BUILD` 行上追加 ` <G|T> k=<n>[!]`；
   - 图形分支每帧刷新该行（计数实时增长）；文本分支在首次打印时显示；
   - 循环结束时 `UniXNULog("diag: page exit=%u drained=%u capped=%u", ...)`。

**未改变**：20 行布局、`UNIXNU_DIAG_TRACE` v1（376 B）、配置扫描、驱动发布流程、启动流程。

---

## 2. 有界清键设计

```
DiagDrainKeys():
  Count = 0
  while Count < 32 and ReadKeyStroke() succeeds: Count++
  if Count == 32: capped = 1; blocked = 1
  total += Count
```

- 持续返回成功 → 最多 32 次读取后**立即返回**，页面继续绘制；
- `mDiagDrainBlocked` 期间：每 tick 只做一次「探测」，成功则继续阻塞、失败（无键）则解除；
- 解除后仍需等到 10 s 强制窗口结束才响应按键；
- 倒计时结束（120 s）**无条件退出到手动菜单**，不依赖任何按键或清键结果。

---

## 3. 镜头前能拍到什么 / 拍不到什么

**能拍到**（页面停留期间）：
- `BUILD 60602 G k=<n>` 或 `T k=<n>`：当前模式 + 已清除按键总数；命中上限时带 `!`（如 `k=32!`）；
- 原有 20 行诊断数据（HOB→配置）+ 底部 `CONTINUE TO MENU IN <n> s`。

**拍不到**（设计决定，非缺陷）：
- **退出原因** `exit=1/2`：只在循环结束瞬间确定，随后菜单立即接管，无法稳定出现在照片里；已写入串口日志
  （`UniXNULog`），report 会记录其含义。

---

## 4. 主机测试（任务第 3 项）

### 4.1 页面函数（`page-host-test.log`，26/26 PASS，外部 `timeout 120` 保护）

真实 `UniXNUUiShowDiagPage` 原文提取（7458 B）编译 + 模拟 GOP/ConOut/ConIn/250 ms 时钟：

| 场景 | 断言 |
|---|---|
| 无按键 | 完整 120/15 s 倒计时，`BUILD 60602 G k=0` |
| **键盘永不停止成功** | 页面出现、读取次数有界（≤32+轮询）、120 s 兜底、`G k=32!`、`exit=1` 入日志 |
| **队列 100 个（远超上限）** | 页面出现、不响应按键、倒计时退出、带 `!` |
| **上限恰好 32** | 上限标志置位、超时退出 |
| **按键释放后再按**（12 s） | 12000 ms 精确退出、`exit=2` 入日志 |
| **输入设备异常**（恒 `EFI_DEVICE_ERROR`） | 清键无进展、页面出现、超时退出 |
| **无输入设备**（ConIn=NULL） | 零次读取、页面出现、超时退出 |
| 文本分支 + 持续按键 | 打印全部行、`T k=`、超时退出 |
| 首帧 | t=0 即绘制 |
| 120 s 倒计时 | 精确 120000 ms 返回 |
| 几何 | 20 行末行 Y < 屏高 |

所有断言同时覆盖：有限调用、首帧出现、≥10 s 可见、最长倒计时、仅手动菜单。

### 4.2 格式化器（`formatter-test.log`，15/15 PASS）

复用 P0-6A 用例（原照片值→恰好 20 行、`UNXNFAT1`、`stage=14`、MAX_UINT64 不越界、哨兵终止、全 ASCII、缺协议 NO TRACE），构建标识更新为 60602。

---

## 5. 镜像与提取校验（任务第 4 项）

| 项 | 值 |
|---|---|
| 镜像 | `out/Mu-chenfeng-p06a1-visibility.img` |
| 大小 | 1,159,168 B |
| SHA-256 | `18de7f7f53f3f13e5d9eeb4ac3198191edbfdbb69408ad6290cb0ca7ba6da379` |
| app | 105,472 B / `1c7789ab9a580f95ef1a7833c4ff17649a7875eeaecf21910c9ff986e7446d49` |
| driver | 9,216 B / `f971ebe6cf2484edccdb2292bcb6c88ee0ec4c82b621ecd8e4ddc845bc1e6d29` |
| 提取=构建 | ✅ 两模块从镜像反向提取后与构建产物**逐字节一致** |
| 构建标识证明 | 反汇编：app `mov w8, #0xecba // =60602`；driver `movk x9, #0xecba` |
| 保留 | BUILD 60601（`33705f67…`）与 diag2–diag5 五个镜像摘要复检未变 |

**UTF-16LE 检查**（修正 P0-6A 的误报）：提取应用内
`CONTINUE TO MENU IN` @99680、`PRESS ANY KEY` @99734、`CONTINUE IN` @98418、`(any key)` @98452。
`FS DETAIL` 未出现属正确（v1 基线不包含该行）。校验脚本现同时检查 ASCII 与 UTF-16LE。

---

## 6. 未证明 / 边界

1. **本轮不声称残留按键是 diag3–5 的历史根因**。有界清键是针对**新代码自身**的加固；
   历史根因仍需真机按 P0-6A 报告的 V0–V4 单变量方案判定。
2. 真机 GOP 时序、BDS 覆盖、页面实际停留时间均未验证（未上机）。
3. `UNIXNU_DIAG_REVISION` 仍未被消费者校验（P0-6A 已记为稳健性隐患，本轮按要求不改接口）。
4. 清键上限 32 是经验值；真机若拍到 `k=32!` 且页面仍正常显示，说明上限生效且键盘确实在持续产生输入。

---

## 7. 复跑命令

```bash
# 1) 新暂存（已存在则跳过）: /home/sx/chenfeng-local/p06a1.work
bash build-logs/p0-6a1/staging.sh

# 2) 应用改动（幂等：重复执行只会在已改过的树上保持）
python3 build-logs/p0-6a1/apply_p06a1.py

# 3) 构建 + 输出镜像
bash build-logs/p0-6a1/build-p06a1.sh

# 4) 主机测试
bash build-logs/p0-6a1/page-host-test.sh
bash build-logs/p0-6a1/formatter-test.sh

# 5) 提取校验
bash build-logs/p0-6a1/verify-image.sh
```

---

## 8. 文件索引

| 路径 | 说明 |
|---|---|
| `out/Mu-chenfeng-p06a1-visibility.img` | **P0-6A1 对照镜像**（`18de7f7f…`，BUILD 60602） |
| `build-logs/p0-6a1/REPORT.md` | 本报告 |
| `build-logs/p0-6a1/source.diff` | 相对 P0-6A 的差异（3 文件） |
| `build-logs/p0-6a1/manifest.json` | 全部摘要、构建标识反汇编证明、测试结果 |
| `build-logs/p0-6a1/page-host-test.log` | 页面 26 场景测试 |
| `build-logs/p0-6a1/formatter-test.log` | 格式化器 15 场景测试 |
| `build-logs/p0-6a1/verify-image.log` | 镜像提取、UTF-16LE、保留项校验 |
| `build-logs/p0-6a1/extracted/` | 从新镜像提取的实际模块 |
| `build-logs/p0-6a1/*.py` / `*.sh` | 全部可复跑脚本 |
| `/home/sx/chenfeng-local/p06a1.work` | 本轮独立暂存目录 |
