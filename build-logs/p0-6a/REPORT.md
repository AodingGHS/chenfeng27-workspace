# P0-6A · 恢复诊断页可见性（离线对照镜像 + ABI 核查 + 主机测试）

**时间**：2026-12-14 08:35–08:45（CST）
**约束**：仅本地离线；未连接手机、未 fastboot、未刷写、未改内核/压缩流/vendor_boot；diag2–5 与 `p04diag` 工作树原样保留。真机复测**未执行**，另行授权。

---

## 0. 结论速览

| 项 | 结论 | 证据 |
|---|---|---|
| 镜像内模块身份 | 5 个历史镜像的 app/driver 全部提取成功，逐一绑定 SHA-256 | `extracted/manifest.json`、`verify-image.log` |
| 生产者/消费者 ABI | 每个镜像内 app 与 driver 由**同一份头文件**编译，无错配；结构体 v1=376 B / v2=400 B，六个 FS 字段插入点 +24 B | `abi_v1.txt`、`abi_v2.txt`、`headers/` |
| diag2 源码可复现性 | 重建源码编译产物与 diag2 镜像内提取模块**逐字节一致** | `build-baseline.log`：`1e4f82a0…` / `f604c381…` 双侧相同 |
| 格式化器主机测试 | 15/15 PASS（含原照片值、满行、MAX_UINT64、哨兵、缺协议、ASCII-only） | `formatter-test.log` |
| 页面函数主机测试 | 13/13 PASS（真实固件函数 + 模拟 GOP/ConOut/ConIn/时钟） | `page-host-test.log` |
| 对照镜像 | `out/Mu-chenfeng-p06a-visibility.img`，1,159,168 B，sha256 `33705f67…`，构建标识 **60601**，20 行，首屏强制 ≥10 s 忽略残留按键 | 本报告 §3 |
| 插件/行数/结构改动 | 相对 diag2 仅 3 处：构建标识 ×2、页面按键策略；结构体与 20 行布局不变 | `source.diff` |

**未能断言**：diag3/4/5 不显示页面的**根本原因**仍未证明。本文给出与证据一致的主假设（残留按键即时关闭页面）和可判定的单变量对照方案（§5），需真机复测。

---

## 1. 镜像内模块提取与身份核对（任务第 1 项）

历史镜像是 Android boot img（`ANDROID!`，kernel-gz + dtb）。解压后为 `[BootShim 112 B][FD 0x300000]`；
FD 外层 FV 内有一个 `EFI_FV_FILETYPE_FIRMWARE_VOLUME_IMAGE` 文件（GUID `9e21fd93-…`），
其 GUID 段（`ee4e5898-…` = LZMA）解压出内层 FV，按 FFS GUID 提取 PE32：

| 镜像 | image sha256 | `UniXNU.efi` bytes / sha256 | `UniXNURamDiskDxe.efi` bytes / sha256 |
|---|---|---|---|
| `p04-diag` | `81a9a244…` | 104,448 / `9f031f0b…` | 9,216 / `f604c381…` |
| `p04-diag2` | `a0204738…` | 104,960 / `1e4f82a0…` | 9,216 / `f604c381…` |
| `p04-diag3` | `f55c8880…` | 105,472 / `c60a8ef1…` | 9,216 / `5dadae4e…` |
| `p04-diag4` | `26c62fb2…` | 105,472 / `3778be74…` | 9,216 / `5dadae4e…` |
| `p04-diag5` | `cfaff88d…` | 104,960 / `bb07f8b7…` | 9,216 / `5dadae4e…` |
| **p06a（新）** | `33705f67…` | 104,960 / `45b3e474…` | 9,216 / `fd5a7845…` |

要点：

1. **driver 在 diag2→diag3 发生字节变化**（`f604c381` → `5dadae4e`），原因是结构体加了 6 个 UINT32；
   app 尺寸 104,960 在 diag2 与 diag5 相同，但 hash 不同（LTO 段填充吸收了小增量），说明**不能用尺寸判同**。
2. 每个镜像内 app 与 driver 的 hash 组合固定（一次构建的两个产物），**没有跨版本混装**。
3. 新镜像的模块由镜像反向提取后与构建输出**逐字节一致**（`verify-image.log`）。

---

## 2. 结构体布局与 ABI（任务第 1 项）

| 字段 | v1（diag2，376 B） | v2（diag3–5，400 B） |
|---|---|---|
| `Signature/Revision/BuildId` | 0 / 8 / 12 | 同 |
| `HobState/HobX0/HobBytes` | 16 / 24 / 32 | 同 |
| `InitrdState/InitrdBytes` | 64 / 88 | 同 |
| `FormatKind/LogicalBytes/ChunkCount` | 120 / 128 / 140 | 同 |
| `FirstFailChunk/FirstFailStatus` | 232 / 240 | 同 |
| `BlockIoState/LastBlock` | 252 / 264 | 同 |
| `VolumesSeen/SourceKind/EntryCount` | 272 / 348 / 344 | 同 |
| **六个 FS 字段** | — | **352–375（新插入）** |
| `FirstFailStage/FirstFailId/FirstFailCode` | 352 / 356 / 360 | **376 / 380 / 384** |
| `TracePresent/Truncated` | 368 / 372 | **392 / 396** |

- 插入点之前的偏移**完全不变**；插入点之后整体 +24 B，与任务书判断一致。
- 消费者 `DiagRender.c` 用 `CopyMem(&Trace, Protocol->Trace, sizeof(Trace))`，大小取自**编译期**。
  同一构建内生产者/消费者同头文件 → 无错配；只有「旧 driver + 新 app」混装才越界读 24 B。**当前所有镜像都不存在混装。**
- 协议版本字段 `UNIXNU_DIAG_REVISION = 0x00010000` 已存在但消费者**未校验**——记为稳健性隐患（不在本次改动范围，避免引入第二个变量）。
- 静态存储寿命：驱动侧 `mDiag` 是驱动模块内的 `STATIC`，驱动常驻不卸载 → 协议指针在整个 DXE 生命周期有效；应用侧 `gDiagConfig` 同为 `STATIC`。

---

## 3. 对照镜像（任务第 3 项）

| 项 | 值 |
|---|---|
| 文件 | `out/Mu-chenfeng-p06a-visibility.img` |
| 大小 | 1,159,168 B |
| SHA-256 | `33705f6709b2702528d27c103ccd7c2500f550ced68d8618a5c38867ded552bc` |
| app | 104,960 B / `45b3e474…` |
| driver | 9,216 B / `fd5a7845…` |
| 构建标识 | **60601**（页面第二行显示 `BUILD 60601`，diag2 为 `20261214`） |
| 页面行数 | **20**（与 diag2 相同，未加 FS DETAIL） |
| 结构体 | **v1 布局（376 B）**，与 diag2 相同 |
| 首屏 | 强制停留 **≥10 s**；前 10 s 内按键一律不响应；10 s 后按键或 120 s 倒计时结束进入**手动菜单**（`Countdown=FALSE`，无自动启动） |
| 性质 | **可见性对照**，不能单独证明原始失败原因 |

相对 diag2 的源码差异（`source.diff`，共 3 个文件）：
1. `UniXNURamDiskDxe.c`：`mDiag.BuildId = 20261214` → `60601`
2. `DiagRender.c`：NO TRACE 回退 `BuildId` → `60601`
3. `Ui.c` 页面函数：`DiagDrainKeys()`（进入前清空按键队列；10 s 边界再清一次）+ 按键只在 `ElapsedMs >= 10000` 后才生效 + 倒计时向上取整、且总时长不得低于 10 s

**来源可复现性证明**：在独立暂存副本 `/home/sx/chenfeng-local/p06a.work` 中，按 diag2 状态重建源码
（去掉 6 个 FS 字段、FS DETAIL 行、6 处合并赋值），干净构建得到
`UniXNU.efi = 1e4f82a0…`、`UniXNURamDiskDxe.efi = f604c381…`，与**从 diag2 镜像里提取的模块逐字节一致**。
因此本对照镜像确实建立在 diag2 基线上，不是 diag5 改标签。

---

## 4. 主机测试（任务第 2 项）

### 4.1 格式化器边界测试（`formatter-test.log`，15/15 PASS）

用 **p06a 树中真实的 `DiagFormat.c`** 编译（`fmtinc/` 提供同版头文件）：

- 缺协议 → `NO TRACE`，且不出现任何阶段行，页面 ≤8 行；
- **原照片值**（P0-5 屏上数据）→ 恰好 **20 行**，`HEAD=554e584e46415431`、`FILESYSTEM FAIL vols=6`、`FIRST ERROR stage=14`、`P0-4 END` 全部命中；
- **满行/长数值**：所有字段取 `MAX_UINT64` / `0xFFFFFFFF` → 不崩、不越界，每行仍是合法 C 字符串；
- **哨兵**：输出缓冲预填 `0xAA` → 使用行全部正确终止；
- **ASCII-only**：所有输出字符在 0x20–0x7E（固件字库只有 ASCII，非 ASCII 会显示成 `?`）；
- 状态分支：`SKIP raw`、未执行 `-` 均正确。

### 4.2 页面函数主机测试（`page-host-test.log`，13/13 PASS）

把 **Ui.c 中的真实 `UniXNUUiShowDiagPage` 原文提取**（`page_under_test.inc`，4165 B）编译，
用模拟的 `gST->ConOut/ConIn`、`gBS->Stall`（250 ms tick）、可控按键到达时间来驱动：

| 场景 | 结果 |
|---|---|
| 文本分支进入（`Mode≠Graphics`） | 打印全部 20 行 + 倒计时 |
| 图形分支进入 | 背景填充 1 次 + 20 行 + 页脚（≥21 次 DrawText） |
| 无 ConOut 无 Gop（headless） | 立即返回、零输出、不崩 |
| 无按键 | 完整倒计时（15 s → 15000 ms 整） |
| **按键在 3 s（残留按键）** | **忽略，保持到 15 s** |
| 按键在 1 s、时长 30 s | 忽略，保持到 30000 ms |
| 按键在 12 s | 12000 ms 立即退出 |
| 20/21/22 行 + **每行 55 字符最长行** | 末行 Y 分别 1254/1311/1368 < 2750，不溢出 |
| 菜单接管 | 页面返回后控制权交回调用方 |

修正了一个真实缺陷：原倒计时用**向下取整**，`Remaining==0` 提前 750 ms 触发——10 秒设置实际只停 **9.25 s**，
低于「至少 10 秒」。已改为向上取整 + 总时长下限 10 s（`source.diff` 中的 `+999` 与双重条件）。

---

## 5. 后续单变量对照方案（任务第 4 项，P0-6B）

每个镜像只改**一个**变量，按顺序上机；每轮记录「是否见到页面 + 停留秒数 + 页面原文」：

| # | 变量 | 与 diag2 的差异 | 判定作用 |
|---|---|---|---|
| **V0** | 对照 | 仅构建标识 60601 | 确认基线环境（应 20 行、正常显示） |
| **V1** | 按键策略 | V0 + 10 s 强制停留/忽略残留按键 | **验证「残留按键即时关闭页面」主假设**；若 V1 能稳定显示而 V0 不稳定，即坐实 |
| **V2** | 渲染行数 | V0 + 仅加 1 行（`FS DETAIL`，字段恒 0） | 单独验证「21 行是否导致不显示」 |
| **V3** | 结构布局 | V0 + 仅 6 个 FS 字段（v2=400 B，不加显示行） | 单独验证跨模块结构体变化的影响 |
| **V4** | 字段读取 | V0 + 6 个字段 + render 的 6 行合并（不加显示行） | 单独验证消费者读新字段的影响 |

**如果恢复文件系统诊断**（在 V1 通过之后）：
- 优先复用现有行：`FILESYSTEM`、`CONFIG OPEN`、`FIRST ERROR` 三行已足够表达卷数量、首错与状态；
- 新增信息（`sfs/fv/blk`、目标卷是否出现）**留在应用侧**（`gDiagConfig` 的本地字段 + 页面局部文本），
  **不加跨模块协议字段**，避免再次动 ABI；
- 目标卷判定改为「记录该卷上 `UniXNUReadFile` 的实际状态」而不是全句柄扫描。

---

## 6. 剩余未知 / 风险

1. **diag3/4/5 不显示页面的根因未证明**。最符合现有证据的解释：diag2 照片页脚是 `PRESS ANY KEY`（图形分支），
   而图形分支的循环是「画页脚 → 查按键 → 退出」，若 ConIn 里带着 fastboot 音量键/上次菜单的残留按键，
   页面会在**一帧内**被关闭，随后菜单立即覆盖——照片自然看不到页面，但这**不等于应用挂死**。
   V1 就是对该假设的判定实验。
2. 未验证真机 GOP 时序（BDS 是否在应用运行前清屏并重绘）。若 V1 仍不显示，下一轮应在页面首次绘制前后各留一次
   `UniXNULog` 串口输出（需可用串口）以确认「已绘制」与「被覆盖」。
3. `UNIXNU_DIAG_REVISION` 未被消费者校验——建议后续单独一轮加上（不改数据结构）。
4. 本轮未上机，页面实际观感/10 s 停留/按键行为待真机复测。

---

## 7. 文件索引

| 路径 | 说明 |
|---|---|
| `out/Mu-chenfeng-p06a-visibility.img` | **可见性对照镜像**（`33705f67…`，BUILD 60601） |
| `build-logs/p0-6a/manifest.json` | 全部摘要、复现性证明、ABI 表、测试结果 |
| `build-logs/p0-6a/source.diff` | 相对 diag2 的源码差异（3 文件） |
| `build-logs/p0-6a/extracted/` | 从 5 个历史镜像 + 新镜像提取的模块与 manifest |
| `build-logs/p0-6a/headers/` | v1/v2 两版头文件 + ABI 探针程序 |
| `build-logs/p0-6a/abi_v1.txt` / `abi_v2.txt` | 结构体偏移表 |
| `build-logs/p0-6a/page_host_test.c` + `page_under_test.inc` | 页面函数主机测试（真实函数原文） |
| `build-logs/p0-6a/test_format2.c` | 格式化器边界测试 |
| `build-logs/p0-6a/extract_modules.py` | 镜像 FV/LZMA/FFS 模块提取器（可复跑） |
| `build-logs/p0-6a/*.sh` / `*.py` | 全部可复跑脚本（staging/构建/测试/校验） |
| `/home/sx/chenfeng-local/p06a.work` | 本轮独立暂存副本（`p04diag` 未被改动） |
