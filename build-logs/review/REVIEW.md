# 代码审查报告 · UniXNU chenfeng27 移植（2026-12-14）

审查范围：工作区 `chenfeng27-workspace`（脚本/日志/文档）、`UniXPkg` 固件代码（暂存树 `p06a1.work`）、三个 device-repos、`~/UniXNU` 上游克隆。全部离线，未操作手机。

---

## 0. 最重要的结论（先说根因）

**「配置文件永远读不到、只有内置菜单」的根因已找到并离线证明：ramdisk 里的 FAT 卷几何被 EDK2 FatPkg 静默拒绝。**

| 卷 | 大小 | 类型 | 簇大小 | 簇数 | EDK2 可挂载 |
|---|---|---|---|---|---|
| `out/firstboot/ramdisk2.img`（**当前真机用**） | 94,286,848 B | FAT32 | 4 KiB (SPC=8) | **22,966** | ❌ `EFI_VOLUME_CORRUPTED` |
| `out/firstboot/ramdisk.img`（B 轮） | 94,187,008 B | FAT32 | 4 KiB | 22,942 | ❌ |
| `payload/payload.img`（**16 MiB 基线，当年能显示菜单那版**） | 16,777,216 B | FAT16 | 512 B (SPC=1) | 32,481 | ✅ |

EDK2 `EnhancedFatDxe` 的 `FatOpenDevice()` 规则（源码 `FatPkg/EnhancedFatDxe/Init.c`）：
- FAT32 要求 **MaxCluster ≥ 0xFFF5（65,525）**，否则返回 `EFI_VOLUME_CORRUPTED`；
- FAT12/16 要求 `MaxCluster < 65,525`；
- 失败时**只写 DEBUG 日志，不安装 SimpleFileSystem，调用方看不到错误**。

我们的 94 MB 卷用 4 KiB 簇 → 22,966 簇，落在 FAT32 的禁区 → 卷被拒 → 没有 SFS → `UniXNUReadFile` 读不到 `\EFI\UniXNU\unixnu.toml` → 回退内置配置 → 屏幕上就是 `no boot entry found` + 内置菜单。**与真机症状完全一致，且解释了为什么 16 MiB 时代是好的。**

已离线验证的修复几何（`build-logs/review/check-fat.py` 可作门禁）：

| 方案 | 簇数 | EDK2 可挂载 |
|---|---|---|
| FAT16，2 KiB 簇（`mkfs.fat -F 16 -s 4`） | 45,933 | ✅ |
| FAT16，4 KiB 簇（`-F 16 -s 8`） | 22,987 | ✅ |
| FAT32，512 B 簇（`-F 32 -s 1`） | 181,262 | ✅ |
| FAT32，1 KiB 簇（`-F 32 -s 2`） | 91,334 | ✅ |

> 官方 UniXNU 文档也明确警告过这个坑：`mformat -F` 可能造出“固件读不了”的卷，推荐 `mformat -T 8192 -h 64 -s 32`（FAT16）。见 §3 来源。

---

## 1. 已排除的假设（避免重复排查）

| 假设 | 结论 | 依据 |
|---|---|---|
| DiskIo/Partition/Fat 未编入固件 | ❌ 排除 | `Include/DXE.inc:41-43` + `APRIORI.inc:42-43` 均在，构建日志有产物 |
| Unicode Collation（EnglishDxe/UC2）缺失 | ❌ 排除 | `DXE.inc:44` + `APRIORI.inc:44` 存在且已构建；Fat 的 Start 不会因此失败 |
| 应用没做 ConnectAll（UniXNU PR #154 的 bug） | ❌ 排除 | `Main.c:126` 调 `UniXNURun` → `UniXNUConnectAll()` 在 `Main.c` 开头无条件执行（`Inject.c:28`，对全部 handle `ConnectController(..., TRUE)`） |
| 解压协议缺失 / packed 几何 / 解压失败 | ❌ 排除 | P0-5 真机诊断：`DECOMPRESS OK loc=0`、`CHUNK 0 OK`、`BLOCK IO OK last=184153` |
| ramdisk 没到设备 | ❌ 排除 | 诊断页 `HEAD=UNXNFAT1`、INITRD 范围正确 |

---

## 2. 代码问题清单

### P0（阻断性，必须修）

| # | 位置 | 问题 | 影响 | 修复 |
|---|---|---|---|---|
| 1 | ramdisk 打包链（`out/firstboot/ramdisk2.img` → packed → vendor_boot） | **FAT32 22,966 簇 < 65,525** | 卷被 EDK2 静默拒绝，配置永远读不到 | 按 §0 表格重打包 + 加入 `check-fat.py` 门禁 |
| 2 | `Ui.c` / `Main.c` | 诊断页与 `Countdown = FALSE` **无条件编入**，无构建/配置开关 | 生产固件永远不自动启动、永远先显示诊断页（P0-7 需分离） | 加 `Pcd`/配置键（如 `[boot] diagnostics`），默认关 |
| 3 | `DiagRender.c:25-28` | `CopyMem(&Trace, Protocol->Trace, sizeof(Trace))` **未校验 `Protocol->Revision`** | 旧驱动+新应用混装会越界读 24 B（v1=376 / v2=400） | 先比 `Revision`，不符按 NO TRACE 处理 |
| 4 | `Config.c:1558-1562` | 诊断的“首错”记录的是**启动卷**（应用所在 FV，无 SFS → `EFI_UNSUPPORTED`），淹没了真正的每卷错误 | 真机诊断页 `CONFIG OPEN FAIL st=0x…003` 其实是 FV 句柄的错，误导排查（本次审查即受影响） | 区分启动卷/其他卷，记录每卷结果；无 SFS 的启动卷不计入首错 |
| 5 | `build-logs/p0-4/P0-5-RESULT.md` | 把 `0x8000000000000003` 标成 **EFI_NOT_FOUND**（实际是 **EFI_UNSUPPORTED**；EFI_NOT_FOUND=0x…0E） | 错误结论进入文档 | 更正文档；并且 EDK2 FAT 读路径不产生 UNSUPPORTED，说明该状态来自 app/非 FAT 路径 |

### P1（健壮性）

| # | 位置 | 问题 | 修复 |
|---|---|---|---|
| 6 | `Menu.c` | `Countdown=FALSE` 且**无输入设备**时仍会在 `FallbackTimeout` 后自动启动 | 诊断/手动模式下强制 `RemainingMs = -1` |
| 7 | `Ui.c` 页面 | `DiagBuildLine(Lines, Count)` 在 `Lines == NULL` 保护之前调用 | 提前判空 |
| 8 | `UniXNURamDiskDxe.c` `RamBlockRead` | 未校验 `MediaId`（约定应返回 `EFI_MEDIA_CHANGED`） | 加比较（只读单媒体，风险低） |
| 9 | `UniXNURamDiskDxe.c` 入口 | HOB 缺失时 `return EFI_SUCCESS`（官方记录的“静默不发布卷”陷阱） | 已有诊断页可识别；建议 DEBUG 日志升级为告警 |
| 10 | `p0-6a1/staging.sh` | `rm -rf "$N"` 无守卫，重跑会销毁暂存树 | 复用 p0-6a 的 `.$$` 守卫写法 |
| 11 | 所有构建/验证脚本 | 硬编码 `/home/sx/...`、`/mnt/e/新建文件夹 (2)` | 提到环境变量 + 检测 |
| 12 | `build-logs/p0-6a/verify-image.log` | “MISSING CONTINUE TO MENU IN” 是 **ASCII 检查误报**（实际是 UTF-16LE，偏移 99680） | P0-6A1 已修；P0-6A 文档需加更正说明 |

### P2（工程卫生）

| # | 问题 | 说明 |
|---|---|---|
| 13 | `scripts/` 有 1320 个一次性脚本 | 建议按阶段归档到 `scripts/archive/`，保留常用构建/验证脚本 |
| 14 | 设备序列号曾在历史提交 `498e8be` 的 3 个文件中 | 当前已脱敏 16 个文件；历史仍在，需 `git filter-repo` 才能彻底清除（未擅自执行） |
| 15 | 每次构建日志 ~2 MB 入库 | 仓库 `.git` 约 30 MB，可接受；建议后续只入摘要 |
| 16 | `diag3–5 不出页面` 仍未证实 | 主假设=残留按键即时关闭（P0-6A1 已加 10 s 强制停留+清键，未上机验证） |

---

## 3. GitHub 现成方案（调研结果，带来源）

| # | 方案 | 与本项目的关系 | 来源 |
|---|---|---|---|
| 1 | **UniXNU PR #154**（2026-11-01）：`UniXNURamDiskDxe` 在 dispatch 期发布 BlockIo → DiskIo→SFS 从未连接 → `fs 0`。官方修法：应用启动时**无条件 ConnectAll** | 我们树里已有 ConnectAll，故这不是当前阻塞点；但确认了“dispatch 期发布块设备”的坑 | [PR #154](https://github.com/UniXNU/UniXNU/pull/154) · [commit 0036d68](https://github.com/UniXNU/UniXNU/commit/0036d686ebc13b677d42abf170f7878b89a79e20) |
| 2 | **官方 FAT 提示**：`mformat -F` 可能产生固件读不了的卷；推荐 `mformat -T 8192 -h 64 -s 32`（FAT16）；`fs 0` = 块设备存在但无可读文件系统 | **直接对应我们的根因** | [docs/guide/boot.md](https://github.com/UniXNU/UniXNU/blob/main/docs/guide/boot.md) · [docs/reference/troubleshooting.md](https://github.com/UniXNU/UniXNU/blob/main/docs/reference/troubleshooting.md) |
| 3 | **EDK2 FatPkg 拒卷条件**（源码级）：FAT32 需 ≥65,525 簇；FAT12/16 需 <65,525；UC2 缺失/扇区大小非法等 → 不装 SFS | 我们的判定依据 | [Fat.c](https://github.com/tianocore/edk2/blob/master/FatPkg/EnhancedFatDxe/Fat.c) · [Init.c](https://github.com/tianocore/edk2/blob/master/FatPkg/EnhancedFatDxe/Init.c) |
| 4 | **NX769J 移植记录**：`fs 0` → 改成 FAT16 后 `fs 1` | 同型问题、同型修复 | [DEVICE-EVIDENCE.md](https://github.com/xwsjjctz/UniXNU-NX769J/blob/841a86ace1caa36c0528fbf6133df36acc41b516/docs/DEVICE-EVIDENCE.md) |
| 5 | **houji（SM8650，iOS 27.0.1 24A446，已到 launchd exec）** | 目标版本最接近的公开移植，可对照固件/打包做法 | [UniXNU-houji-ios27](https://github.com/hannana-26/UniXNU-houji-ios27) · [设备页](https://github.com/UniXNU/UniXNU/blob/main/docs/zh/devices/houji-hannana-26.md) |
| 6 | 官方诊断页/失败屏做法：GOP 直绘、失败即停屏、panic_screen、入口色带 | 我们的诊断页方向与官方一致；可补“失败即停屏” | [docs/guide/debugging.md](https://github.com/UniXNU/UniXNU/blob/main/docs/guide/debugging.md) |
| 7 | iOS 27 XNU 生态（sheng/houji/amethyst、DarwinBoot、XnuPrelink） | P1-1 阶段的参考 | [UniXNU-sheng](https://github.com/UniXNU/UniXNU-sheng) · [DarwinBoot](https://github.com/UniXNU/DarwinBoot) · [XnuPrelink](https://github.com/UniXNU/XnuPrelink) |
| 8 | peridot（SM8635，同 SoC）两个 WIP 仓，官方注明“无真机结果” | 同 SoC 参考，参考价值有限 | [hoshikv/UniXNU-peridot](https://github.com/hoshikv/UniXNU-peridot) |

> 备注：调研确认 **iPad Pro/Air M1 并不是 UniXNU 的移植目标机型**（iPad 只作为内核 donor 出现在 OS profile 里）；此前工作区里以 “iPad-firstboot” 命名的镜像只是文件名沿革，不要据此判断目标。

---

## 4. 下一步方案（建议顺序）

### 第 1 步（阻断解除，最高优先）——重打包 ramdisk 并验证
1. 从当前 `ramdisk2.img` 取出全部内容（`/EFI/UniXNU/unixnu.toml`、Payloads 等），用 **FAT16/2 KiB**（或 FAT32/512 B）重建同尺寸被占用卷；
2. 跑 `build-logs/review/check-fat.py` 门禁（必须 `EDK2-mountable=True`）；
3. `mcopy`/`mtype` 校验内容与原件逐文件摘要一致（不丢文件）；
4. 重新 packed（UNXNFAT1，chunk=1 MiB，逻辑大小 94,286,848）→ 重封装 vendor_boot（**需要用户授权改 vendor_boot**）；
5. 真机验证：诊断页应变为 `FILESYSTEM OK`、`CONFIG OPEN OK`、`CONFIG SRC external`，然后出现我们自己的启动项（P0-7 自然达成）。

### 第 2 步（并行，离线）——代码小修
- P0 #2/#3/#4、P1 #6/#7/#8/#12：见 §2 表格，逐一提交。
- 把 `check-fat.py` 加入打包脚本，任何后续 ramdisk 变更强制过门禁。

### 第 3 步（P0-6C，若第 1 步后仍异常）
- 按 P0-6C 任务书做**句柄级**追踪：对 ramdisk 句柄打印 `DevicePath/BlockIo/DiskIo/SFS` 四协议存在性 + `ConnectController` 返回码 + LBA0 的 BPB 字段（含簇数计算）。
- 判读：Connect 后 DiskIo 出现但 SFS 无 → BPB 仍被拒；两者都出现 → 连接问题；Connect 报错 → 驱动未 dispatch。

### 第 4 步（P0-7 / P1-1）
- P0-7：诊断开关化，恢复外部菜单与倒计时自动启动。
- P1-1：XNU 首屏，按官方 bring-up 阶梯（UEFI→UniXNU→Payload→DarwinBoot），参考 houji/sheng 的 24A446 做法。

### 第 5 步（工程卫生）
- 设备序列号历史清理（需你确认是否改写历史）；
- `scripts/` 归档；文档更正（EFI 状态、UTF-16 误报）。

---

## 5. 交付物

| 文件 | 说明 |
|---|---|
| `build-logs/review/fat-geometry.py` / `fat-candidates.sh` / `fat-candidates.log` | FAT 几何审查与候选修复验证（本次核心证据） |
| `build-logs/review/check-fat.py` | **EDK2 挂载门禁脚本**（可复跑，退出码非 0 表示会被拒绝） |
| `build-logs/review/fat-fix-demo.log` | 修复方案离线演示 |
| `build-logs/review/targeted-checks.log` | 固件代码定向审查（渲染/配置/驱动） |
| `build-logs/review/fv-check.log` | EnglishDxe/DiskIo/Partition/Fat 在固件中的核实 |
| `build-logs/review/repos-content.log` | device-repos 内容清单 |
| 本报告 | `build-logs/review/REVIEW.md` |

**未做**：未修改任何固件/镜像/vendor_boot，未上机；重打包修复需你授权（会改 vendor_boot）。
