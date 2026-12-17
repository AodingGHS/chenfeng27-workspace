# 全量代码审查报告（2026-12-14）

审查基线：主工作区 `HEAD = b92690b`（工作树另有未提交的 `build-logs/push/final3.log`、`diagnostics/p09a/`、`diagnostics/p09b/`、`build-logs/review/` 等）。全程离线只读，未操作手机、未改写任何源码或镜像。本报告只做审查，没有附带修复提交。

## 0. 结论摘要

最严重的问题仍是“要上机的镜像本身不可用 / 与记录不符”，其次是设备脚本的数据安全风险和 NativeUfs 的 SMMU 接管判断。按严重度排序：

1. **磁盘上真正的“首屏 golden” `vendor_boot` 仍然是会被 EDK2 拒绝的 FAT32 几何，并且包内四个文件是旧版**（旧 ADT 无 TrustCache 槽、原始 IM4P TrustCache、旧 469 B 配置），同时其 SHA-256 与 `STATUS.md` 第 195 节 / `porting.toml` 记录的 `bf819d63…` 不一致，实际为 `51a1764e…`。
2. `scripts/restore-android.ps1` 与 `scripts/run-image.ps1` 的 P0-8 数据/误报问题**一条都未修复**（同一 HEAD）。
3. `chenfeng-m1/NativeUfs/SmmuTakeover.h` 的 `ownBank` 字段解码错误仍存在，自带反例测试仍失败（断言中止）。
4. `NativeUfs.cpp::adoptAndRead()` 把 UTRLBA 的总线地址直接当作 CPU 物理地址映射并清零 16 KiB，与其他路径显式加 `gDmaBias` 的做法矛盾，在 chenfeng 上触发会写错物理页。
5. 其余：NativeUfs 一半测试编译/运行失败；`native-ufs-nois` 规避被 `hostIssue/hostClearUcd` 绕过；`native-ufs-smmu-skip` 会把零拷贝静默关死；多个门禁脚本（loader layout、硬件参考刷新、prelink 策略推导、P08 打包/校验工具）存在漏检或脆弱点；仓库里仍有未脱敏的设备序列号与私有对话片段。

## 1. 审查范围与方法

### 1.1 盘点

| 类别 | 数量 / 说明 |
|---|---|
| Git 跟踪文件 | 4,023（其中 `build-logs/` 占 2,500+，绝大多数是日志） |
| 跟踪的 shell 脚本 | 1,420 个 `*.sh`（`scripts/` 约 1,297 个，多为一次性历史脚本） |
| 跟踪的 Python | 151 个 `*.py`（`ios27/` 校验器、`scripts/` 工具） |
| 跟踪的 PowerShell | 12 个 `*.ps1` |
| 非日志、非 `scripts/` 的代码 | 148 个文件约 19,872 行（DarwinBoot、Mu chenfengPkg、NativeUfs、device-repos 源码、题树、ios27 等） |
| 未被 Git 跟踪但存在于工作区 | `chenfeng-handoff/`、`chenfeng-mu/`、`chenfeng-m1/`、`ref-peridotPkg/`、`device-repos/`（3 个独立克隆）、`twrp-device-tree/`、`out/`、`diagnostics/p08,p09a,p09b`、`build-logs/review/` 等 |

### 1.2 机器检查结果（本轮实际执行）

| 检查 | 结果 |
|---|---|
| `python3 -B -m unittest discover -s ios27 -p 'test_*.py'` | **34/34 通过**（Python 3.14.4，WSL） |
| 151 个跟踪 `*.py` 的 UTF-8 解码与 AST 解析 | **全部通过** |
| 12 个 `*.ps1` 的 PowerShell AST 解析 | **全部通过** |
| 1,420 个跟踪 `*.sh` 的 `bash -n` | **2 个失败**：`scripts/status-165.sh:81`（Python 代码落在 heredoc 外）、`scripts/uefi-inventory.sh:18`（`gBS->HandleProtocol` 的 `>` 未引用）——与 P0-8 第 28 条一致，未修复 |
| NativeUfs 主机测试（GCC 14 / `-fsanitize=address,undefined`） | 通过：`CompletionWait`、`RootDiagnostics`、`RootPublication`、`RootLayout`（需 `-lcrypto`）、`TransferPoll`；**失败/无法编译**：`SmmuTakeover`（运行断言第 25 行中止）、`ChenfengM1`/`RootCommands`/`RootCommandsBridge`（`kIOReturnUnsupported` 未声明）、`RootWindowRead`（第 80 行 `0ULL` 与 `UINT64_MAX` 类型推导冲突，GCC 与 Clang 21 都报错）、`RootPathBridge` 与 `VerifiedTableCache`（缺外部 `verified_root.h`）、`RootCommandsArm64`（缺提取出的 `RootHardwareExtracted.h`） |
| 镜像实测（解码当前 `out/vendor_boot-chenfeng27-firstboot.img` 内的 `UNXNFAT1`） | FAT 大小 94,286,848 B、扇区 512、SPC=8、FAT32、**22,966 簇** → 低于 EDK2 FAT32 下限 65,525；同盘 `out/firstboot/ramdisk2.img` 相同；`out/vendor_boot-chenfeng-p07-fat96.img` 为 96 MiB / SPC=2 / 97,526 簇，可通过 |
| EDK2 规则对照（本机 `~/mu-silicium/Mu_Basecore/FatPkg/EnhancedFatDxe/Init.c:374-396`） | `MaxCluster < FAT_MAX_FAT16_CLUSTER` 时 FAT32 返回 `EFI_VOLUME_CORRUPTED`；FAT12/16 则相反。与 `build-logs/review/REVIEW.md` 的根因结论一致 |
| Mu 静态表程序化核对 | `MemoryMapLib.c` 58 项无重叠；`ConfigurationMapLib.c` 39 项无重复键；Mu `SimpleFbDxe` 的 GOP 基址取 `Display_Reserved.Address`，与 `ios27/check_display.py` 的 `0xe3940000 / 1236x2750x32 / 4944` 一致 |
| 密钥/令牌扫描（跟踪代码 + 文档，排除日志） | 未发现 `ghp_`、`github_pat_`、`sk-`、AKIA、私钥块；但发现设备序列号残留，见 §4 |

### 1.3 覆盖边界

- 逐行审阅了：`chenfeng-handoff/DarwinBootPkg/Driver` 全部源码（`LoaderInputs.h` 与 `DiagFont.h` 只抽查/定位关键函数）、`chenfeng-mu` 的 C/Python/DSC/FDF、`chenfeng-m1/NativeUfs` 的全部头文件与测试、`NativeUfs.cpp` 的 `adoptAndRead`/`hostBringUp`/DMA/SMMU/中断/等待/存储窗口/启动入口相关约 1,500 行及全局风险模式扫描、`ios27/` 全部 Python 校验器与大部分 C++ 主机测试、`diagnostics/p08` 与 `p09a` 全部代码、三个 `device-repos` 的配置/DTS/脚本、`twrp-device-tree`、`ref-peridotPkg` 与 `chenfeng-mu` 差异、`Start-DeepSeek.*`。
- 只做了机械检查或统计抽查的：1,420 个一次性 shell 脚本（语法、危险模式、最近使用的 ~30 个）、`NativeUfs.cpp` 中约 2,400 行实验/诊断分支、1,759 个历史日志。
- 未纳入结论的：审查期间才出现且仍在写入的 `diagnostics/p09b/pack.py`（未跟踪 WIP）；WSL 中 `~/UniXNU-fork`、`~/mu-silicium`、`~/UniXNU` 等外部克隆（仅在核对 FAT/头字段/GOP 行为时引用）。

## 2. P0 问题（阻断或直接造成数据/硬件风险）

### P0-1 当前首屏 `vendor_boot` 内嵌 FAT 会被 EDK2 静默拒绝，且内容/摘要与文档不符（复核 `build-logs/review/REVIEW.md` 并补充）

**位置与事实**

- `scripts/firstboot-package2.sh:50-54` 与 `build-logs/firstboot/README-firstboot.md:37-42` 仍用 `mkfs.fat -F 32 -s 8` 在 ~94 MiB 卷上建 FAT32：4 KiB/簇 → 22,966 簇。EDK2 `FatOpenDevice`（`Init.c:392-396`）要求 FAT32 ≥ 65,525 簇，否则返回 `EFI_VOLUME_CORRUPTED` 且不安装 SimpleFileSystem，UniXNU 读不到外部 `unixnu.toml` 和内核文件。
- 本轮直接从磁盘上的 `out/vendor_boot-chenfeng27-firstboot.img` 取出 packed ramdisk 并用 `unixnu.ramdisk.decode()` 解码，BPB 为：扇区 512、SPC=8、FAT32、总扇区 184,128、簇数 **22,966**。`out/firstboot/ramdisk2.img`、`out/firstboot/ramdisk.img` 同样不可挂载。
- **内容也不对**：当前镜像内只有旧四件套：
  - `kernel.macho` = `170b7605…`（与文档一致）
  - `kernel.macho.adt` = `b1108217…`，10,552 B（旧 ADT，没有 `TrustCache` 槽位）
  - `kernel.macho.trustcache` = `80b03648…`，91,753 B（原始 IM4P，不是 P09A 校验过的 91,736 B bundle `d716524c…`）
  - `unixnu.toml` = `e7bb96c7…`，469 B（对应 `type="xnu"` 的旧配置）
  - 这与 `STATUS.md` 第 195 节（10,604 B ADT、91,736 B bundle、510 B 配置）以及 `diagnostics/p09a/REPORT.md` 的候选文件都不一致。
- **摘要不一致**：磁盘实际 SHA-256 为 `51a1764e63ef86c7230ffd178b0731177263f788d6607d7ff349fdf648525a3d`（旧 `firstboot-package3.log` 的 C 轮产物；`build-logs/p0-1/REPORT.md` 已记录过这处漂移），而 `device-repos/UniXNU-chenfeng27/porting.toml:58-60` 和 `STATUS.md:7541-7551` 仍写 `bf819d6388e2cb1e386d5ef4fe8df2a3442737196d9288cceb3ccf16771f84ae`。

**影响**：即使上机，UEFI 也只会看到不可挂载的卷并退回内置菜单；就算 FAT 几何修好，旧 ADT + 旧 TrustCache 也会在加载器第 13 阶段被拒（`DarwinBoot.c:1101-1109`）。

**建议**：以 `diagnostics/p09b` 的思路从 `out/vendor_boot-chenfeng-p07-fat96.img` 的 96 MiB / SPC=2 几何重建，并装入 P09A 候选 ADT + bundle；把 `check-fat.py` 与完整文件摘要校验设为打包脚本的硬门禁；删除/改写 `firstboot-package2.sh` 和 README-firstboot 中旧的 `mkfs -s 8` 命令；同步 `porting.toml`、`STATUS.md` 与实际文件摘要。

### P0-2 `scripts/restore-android.ps1` 仍默认清空用户数据且不检查任何退出码（P0-8 第 1、2 条，未修复）

- 第 22 行 `$ErrorActionPreference = 'Continue'`，第 30 行 `Devices()` 只做字符串拼接匹配 `fastboot`/``"`tdevice"``——多台设备、错误机型、错误槽位都无法辨认。
- 第 54-59 行无条件写 `vendor_boot_a`、`vendor_boot_b`、`misc`；`-KeepUserdata` 也照写。第 61-65 行默认 `erase metadata` + `fastboot -w` 清数据。
- 第 55/57/59/63/64/68 行把输出截成最后一行管道后不查 `$LASTEXITCODE`；失败与超时仍会打印 `restore: done` 并返回 0。`C:\cf\restore\restore-android.ps1` 仍是同一份危险逻辑。
- **建议**：暂停使用；在替代实现中改成默认仅预览、显式 `-Commit`、逐步检查 `$LASTEXITCODE`、先确认唯一设备/机型/槽位/镜像摘要，清数据必须二次确认且永不默认。

### P0-3 `scripts/run-image.ps1` 写失败后仍会执行 `fastboot boot`，`-NoBoot` 也可能返回 0（P0-8 第 2、3 条，未修复）

- 第 15 行 `Continue`；第 44-50 行 `fastboot flash vendor_boot_a` 与 `fastboot boot` 都只输出最后一行、不判退出码；第 46 行 `if ($NoBoot) { exit 0 }` 在刷写失败时同样返回 0。
- 第 31-35 行见到任意 Android 设备就自动重启到 bootloader；固定刷 `vendor_boot_a`；不做镜像/恢复文件摘要、机型、slot 或 `uefi` 匹配；`C:\cf\uefi.img` 是 12-11 的旧副本（`build-logs/p0-1/REPORT.md` 已指出）。
- **建议**：弃用；或按 P0-8 计划改为显式参数（序列号、槽位、镜像、校验摘要、恢复包）并在任何一步非零时立即停止。

### P0-4 NativeUfs SMMU 接管计划器仍会误判 `ownBank`，自带反例仍失败（P0-8 第 14、15 条，未修复）

- `chenfeng-m1/NativeUfs/SmmuTakeover.h:57`：`ourBank` 用 `(s2cr >> 16) & 3` 判断类型、低 8 位判断 bank；第 67/70 行却用 `(s2cr & 3U) == 1U` 判断“已翻译的自身 bank”，把 S2CR 低位当成类型位。反例 `tests/SmmuTakeover.cpp:25`（`S2CR=1`）期望拒绝，实际 `ownBank=true, bank=1` 被接受，测试在 `assert(plan().error)` 处 SIGABRT。
- 第 48-77 行的单遍循环在匹配到自身流后中途修改 `p.bank`（第 70 行），之前迭代的 `ourBank` 检查与冲突检查不会按新 bank 重做；结果与记录顺序有关，且 `p.ownBank` 为真时跳过第 79-82 行的 SCTLR/CBA2R 检查。
- `NativeUfs.cpp:401-443` 的 `smmuBypassStream()` 在存储接管前直接调用 `configureUfsSmmu(plan, …)`，因此该误判会进入真实硬件路径。
- **建议**：按 ARM SMMUv2 定义统一解码 S2CR 字段，先收集全部有效流匹配和占用 bank，再一次性校验（范围、类型、SCTLR/CBAR/CBA2R、是否被其他流占用），无法证明独占时拒绝；修复后保持并扩展 `SmmuTakeover.cpp`。修复前不得在实机启用 NativeUfs 存储接管。

### P0-5 `NativeUfs::adoptAndRead()` 把总线地址当 CPU 物理地址映射并清零（新发现）

- `chenfeng-m1/NativeUfs/NativeUfs.cpp:457-473` 从 `UTRLBA/UTRLBAU` 读出 `fwList`（控制器看到的总线地址），直接用 `IOMemoryDescriptor::withPhysicalAddress(fwList, 16384, …)` 映射后 `zero32(virt, 16384)` + `cacheClean`，并继续把该区域当请求表/命令描述符写。第 490 行又把 `phys = fwList` 交给 `smmuBypassStream()`。
- chenfeng 上内核物理地址 = 总线地址 + `0x800000000`（作者自己在第 1331-1340 行写明，并在 `fwcmd`/`ring6`/`report` 路径（第 1420-1427、1509-1515 行）先检查 `gDmaBias` 再 `mapPhys(bus + gDmaBias, …)`）。`adoptAndRead` 是唯一没有加 bias 就直接 map/写 UTRLBA 地址的路径。
- 触发条件：boot-arg `native-ufs-probe=3/4/5/9`（`NativeUfs.cpp:3696`）。这是旧 SM8550 诊断路径，当前首屏/root 流程不走，但在 chenfeng 上使用会清零错误物理地址的 16 KiB（该低地址通常不是 RAM），可能直接挂死或破坏固件内存。
- **建议**：删除该旧路径，或改为强制要求 `gDmaBias` 后用 `mapPhys(bus + gDmaBias, …)`，并对 `fwList` 做上界/对齐/区间校验。

## 3. P1 问题（功能、正确性、门禁可靠性）

### P1-6 NativeUfs 测试与构建仍不完整（P0-8 第 16-18 条，复核仍成立）

- `RootCommands.h:671` 引用 `kIOReturnUnsupported`，`tests/RootCommandsBridge.cpp:11-13` 的测试桩没有该常量 → `ChenfengM1.cpp`、`RootCommands.cpp`、`RootCommandsBridge.cpp` 全部编译失败。
- `tests/RootWindowRead.cpp:80` 的 `{0ULL, UINT64_MAX}` 在 LP64 上类型不一致，GCC 与 Clang 21 均拒绝编译；应显式写 `uint64_t{0}, uint64_t{UINT64_MAX}` 或 `std::initializer_list<uint64_t>`。
- `tests/RootPathBridge.cpp`、`tests/VerifiedTableCache.cpp` 依赖仓库外的 `verified_root.h`；`tests/RootCommandsArm64.cpp` 依赖未随仓库提供的 `RootHardwareExtracted.h`；`check_root_path_host.py` 默认依赖 Homebrew 路径。缺少“依赖缺失=跳过”和“真实失败”的区分。
- **建议**：先修测试桩与类型问题，把外部依赖生成步骤纳入测试入口或在缺失时明确 skip 并标注覆盖缺口。

### P1-7 `native-ufs-nois` 规避并未覆盖所有 IS(0x20) 访问（新发现）

- 注释 `NativeUfs.cpp:60-62`、`RootCommands.h:77-79` 声明设置 `gNoIS` 后“不得读 0x20（IS）”，但 `RootCommands.h:136`（`hostIssue`）、`RootCommands.h:182`（`hostWrite(0x20, 1)`）、`RootCommands.h:240`（`hostClearUcd`）仍然无条件读写 `IS`；`RootCommands.h:66` 的 `gNoRead` 也只影响轮询端口，不影响发命令/清 UCD。`RootQueue.h` 的 `hostCheckAdopt/hostStopQueue`、`NativeUfs.cpp:1108/1114` 的 `hostInterrupt`、`hostDme`（第 1234/1239/1242 行）同样直读 0x20。
- 影响：用 `native-ufs-nois` 排除“读 IS 导致卡死”的实验不可靠（每个命令在提交前就碰了 IS）。**建议**：统一封装 `hostReadIs/hostWriteIs`，在 `gNoIS`/`gNoRead` 下跳过或改用内存完成字（OCS）。

### P1-8 `native-ufs-smmu-skip` 静默将零拷贝上限设为 0（新发现）

- `NativeUfs.cpp:1265,1821-1824` 跳过 SMMU 时 `gHost.smmu == 0`；随后第 1992-2009 行 `idr2 = gHost.smmu ? read32(...) : 0`，`ufsSmmuAddressBits(0)==0` → `width=0` → `limit=0` → `gDmaLimit=0`。
- `hostDmaAddress()`（第 1136-1142 行）见到 `address >= gDmaLimit` 恒返回 0 → `hostBuildPrds()` 恒返回 0 → 所有 I/O 退化为槽位 128 KiB 中转拷贝；但 `hostReachable()`（第 1166-1176 行）在跳过 SMMU 时又返回 true，两个函数语义自相矛盾。
- **建议**：跳过 SMMU 时按控制器寻址能力（`wide ? ~0ULL : 0x100000000ULL`）设置 `gDmaLimit`，不要设为 0。

### P1-9 DarwinBoot / 诊断固件的 P0-8 遗留（复核仍存在）

- `DarwinBoot.c:1451-1453,1455-1471`：失败/拒绝路径最终都进 `CpuDeadLoop()`，`return Status` 不可达；`Fail` 清理后不再返回菜单。作为“失败停屏”策略可以理解，但需与 `UniXNU` 的退出/回收路径明确区分（P0-8 第 6 条）。
- `chenfeng-mu/.../Diag/ChenfengDiagDxe.c`（P0-8 第 8 条）：
  - 第 115 行读取 64 位 HOB 数据前未检查 `GET_GUID_HOB_DATA_SIZE(Hob) >= 8`；
  - 第 117 行只校验 FDT 头后即解引用外部地址，未确认地址位于可读内存；
  - 第 129 行 `End - Start` 在 `End < Start` 时无符号下溢；
  - 第 130-134 行不验证 `Start/End` 范围与长度就读取 16 字节；
  - 第 143 行 `%a` 输出未确认在 `Len` 内有终止符；
  - 第 152 行固定 `Stall(20s)` 不可配置。该驱动当前不在 `chenfeng.fdf/dsc` 中（仅诊断构建会加），但代码仍会误导后续诊断。
- TrustCache 原始容器问题仍在：`firstboot-package2.sh:46` 直接复制 `StaticTrustCache`，`ValidTrustCaches()`（`DarwinBoot.c:430-456`）按集合解析会把计数读成 1,711,375,152 > 128 而拒绝（P0-8 第 5 条；实测包内 `80b03648…` 即原始文件）。

### P1-10 打包/校验脚本链的旧问题（P0-8 第 19-26 条，逐项复核）

| 脚本 | 已核实的问题 |
|---|---|
| `scripts/adt-generate.sh` | 无 `set -e` 且第 6 行把全部输出重定向到日志，Python 失败后仍会执行第 79 行 `echo ADT_GENERATE_DONE` 返回 0；第 27 行写 `out/firstboot/kernel.macho.adt`，而 `firstboot-package2.sh:16` 读 `build-logs/firstboot/kernel.macho.adt`，新旧路径分离，可能打入旧 ADT；第 34 行用 `dt.read_fdt(adt)` 校验 Apple 格式 ADT（日志中曾报 `Invalid FDT header` 却仍输出 DONE）；第 18-19、3 行硬编码 WSL 路径 |
| `scripts/firstboot-package2.sh` | 第 50-54 行 FAT32 `-s 8` 几何错误；第 46 行原样复制原始 TrustCache；第 67 行硬编码另一用户的 `~/UniXNU-fork/scripts` |
| `scripts/verify-vendor-boot.py` | 第 16/21/23 行把 ramdisk 大小读在偏移 16、DTB 大小读在 2096、表项数读在 2108；对照工作区实际镜像头与 `~/UniXNU-fork/scripts/unixnu/vendor_boot.py:53-56`，v4 布局应为 **24（ramdisk 大小，20 为地址）、2100（dtb_size）、2116（table_count，2112 为 table_size、2120 为 entry_size）**。旧脚本比较的也是不存在的 `vendor_boot.img`/`vendor_boot-chenfeng-xnu.img` |
| `scripts/validate-trustcache.py` | 第 17 行先 `u32(0)` 再在第 19 行判 `size < 8`，4 字节以下输入抛 `struct.error` 而非干净拒绝 |
| `diagnostics/p08/pack.py` | 第 10-13、19-22 行写死旧 `ramdisk2.img`、`Mu-chenfeng-p06c-volumes.img` 等摘要；第 62 行只校验 `unixnu.toml` 哈希前缀 `e7bb96c7`；只证明重放 P0-7，不能证明 60801/P09A 新组合 |
| `diagnostics/p08/inspect13.py` | 固定读取 `out/vendor_boot-chenfeng-p07-fat96.img` 并断言旧反例（缺槽、校验失败），不会自动检验新输出 |
| `diagnostics/p08/host_replay.c` | 第 90/112 行 `malloc` 未判空、`logical` 无上限且第 103 行 `logical + chunk - 1` 可溢出；`logical` 很大时 `malloc` 失败后解压写入空指针；第 174-177 行 `fopen/fwrite` 结果未检查，写盘失败仍打印成功输出 |
| `scripts/unwrap-trustcache.py` | 仍只输出内部模块却称 bundle（P0-8 第 22 条，未改） |

### P1-11 `ios27/check_loader_layout.py` 的“四元组一致”漏检了 16 KiB 越界（新发现）

- `build-logs/sm8635/ios-27.0.1-24A446/loader-layout.json` 实际值：`physBase=0x8c0004000`、`memSize=0x200000000`、`memSizeActual=0x200000000`、`topOfKernelData=0x8c5950000`；ADT 声明 `dram-base=0x8c0000000`、`dram-size=0x200000000`，DRAM 末端 `0xac0000000`。
- `physBase + memSize = 0xac0004000`，比 ADT 的 DRAM 末端多 **0x4000（16 KiB）**。脚本第 63-67 行只检查 `physBase` 在区间内、`topOfKernelData` 不超过末端、`memSize == dram_size`，没有检查 `physBase + memSize` / `physBase + memSizeActual` 的上界，却输出 `quaternion_consistent: true`。
- 第 49-51 行是死代码（`if False else 0`，`reservations_in_window` 恒为 0）；第 52-53 行只拿 `first_android_reservation` 单点与窗口末端比较，并未用全部保留区求交。
- **建议**：补上 `physBase + memSize* <= dram_end`（以及保留区完整求交）的拒绝条件，再重新评估 8 GiB 窗口起点/大小（例如把窗口缩小 16 KiB 或与 ADT 对齐）；如果 XNU 语义允许该越界，需在门禁里写明依据。

### P1-12 `ios27/refresh_hardware_reference.py` 用 `assert` 当安全门禁且节点匹配过宽（新发现）

- 第 78-80 行用 `assert` 检查“不得删除节点 / 变更只能落在允许节点 / 必须有变更”。`python -O` 会移除全部断言 → 任意 DTB 变化都会直接覆盖 `build-logs/.../hardware.dtb` 并写刷新记录。
- `allowed`（第 75-76 行）用 `any(u in key for u in allowed)` 对路径做子串包含，任何路径里带 `ufsphy`/`apps_smmu` 等片段的节点都会被放行，且对允许节点的任意属性变化都放行（未限制到具体属性）。第 69-71 行 `expected` 是未使用的占位集合。
- **建议**：改用显式 `raise ValueError`，按 `(节点完整路径, 属性名)` 白名单精确比对，并在脚本开头禁止 `-O` 运行。

### P1-13 prelink 记录解析与策略推导过于宽松（新发现）

- `device-repos/UniXNU-chenfeng27/scripts/prelink-logged.py:109-122`：`dump_layout` 遍历 load commands 时不检查 `length >= 8` 与偏移边界（畸形内核会 `struct.error` 崩溃）；第 115 行 `data.index(b'\0', offset+name_at)` 的搜索上界是文件末尾而不是 `offset+length`，缺少 NUL 或标识名过长时可能读到后续数据或抛 `ValueError`。
- `ios27/derive_prelink_policy.py:46-61`：`parse_record` 对 `missing/stubbed/branch` 之外的非空行、列数不匹配的行静默忽略；`int(count)` 接受负数；同一 owner/address 重复出现时后值覆盖前值。截断或畸形记录可能推导出更宽松/更严格的策略而不报错。
- `derive(record, …, required)`（第 73-87 行）把 `required_original_branches` 静默收缩为“记录中仍保留的 required 子集”（测试第 41-52 行也按此行为编写）。若真实记录因为构建异常缺少某个 required 分支，直接 `--write` 会把策略放松到通过，而不是拒绝。
- **建议**：解析时对未识别行/负计数/重复地址报错；若任一 required 分支不在记录中，默认拒绝生成策略（需要显式 `--allow-missing-required` 才降级并打印警告）。

### P1-14 `Start-DeepSeek.py` 配置校验是黑名单而非白名单，且启动器 cmd 有穿透（新发现）

- `Start-DeepSeek.py:42-52` 的 `validate()` 只核对 `model`、`model_provider`、`model_catalog_json` 和 deepseek provider 的 3 个字段，并禁止 3 个认证字段 + `requires_openai_auth`。`%LOCALAPPDATA%\ChenfengDeepSeek\config.toml` 里若存在其他合法 Codex 配置键（如 `notify`、`mcp_servers`、其他 `model_providers.*`、`model_instructions_file` 等），校验仍通过，随后会把 API Key 通过环境变量交给该配置启动的 Codex。既然该校验的目的是“输入密钥前确认配置未被改动”，应对整个解析结果做严格等值比较（或只允许已知键集合）。
- `Start-DeepSeek.cmd`：`:missing` 分支打印提示后没有 `exit /b 1`，会继续落到 `:failed` 再打印“Launch failed”并 `pause`。`Start-DeepSeek.cmd:4` 写死 `Python312` 路径。
- `Start-DeepSeek.py:57` 的模型目录摘要固定，目录内容与文件一致，未见问题。

### P1-15 其它代码级缺陷（新发现，按严重度较低）

- `chenfeng-handoff/DarwinBootPkg/Driver/MemoryWindow.h:341-374`：`DarwinOutsideRangesEx` 用固定 16 项的 `SegStart[16]/SegEnd[16]` 对每个 free run 做排除区间切分，`if (NextCount < 16)` 会静默丢弃超过 16 段后的片段。对 `darwinboot-memory-outside` 是有意保守（少报外部可用内存，不会多报），但如果将来复用于能力表以外的用途需要改为显式上限错误。
- `ios27/check_mr3.py:50`：`min(max(a,x) for x,y in reserved if x<b and y>a)` 在没有保留区与描述符相交时会抛 `ValueError` 而非结构化错误；当前固定输入下不触发。
- `ios27/check_fileset.py:14`：循环内 `struct.unpack_from("<II", data, at)` 前未检查 `at+8 <= end`；畸形输入会抛 `struct.error`。主循环第 19 行 `data.index(b"\0", at+pos, at+n)` 无 NUL 时也是 `ValueError`，虽有异常但类型不统一。
- `ios27/check_selection.py`：`stage_tree` 的临时目录有 `finally` 清理，但 `board_copy()`（第 66-85 行）和 `variant()`（第 88-99 行）每次调用都 `mkdtemp` 且从不删除，反复运行会在系统临时目录残留多份 board/profile 副本（含测试用错误策略文件）。
- `chenfeng-mu/Platforms/Xiaomi/chenfengPkg/DeviceBuild.py:93`：`if os.path.splitext(f) not in [".txt", ".md"]` 拿元组与字符串列表比较恒为真，导致任何 `BaseTools` 路径变化都触发全量包列表；应改为 `os.path.splitext(f)[1] not in (...)`。
- `chenfeng-handoff/make-chenfeng-adt.py`：见 §4 旧脚本说明（同时属于正确性风险）。

## 4. P2 问题（工程卫生、文档/材料一致性、隐私）

### P2-16 仍被跟踪的文件里有设备序列号与私有对话摘录（与 README/P0-8 第 29 条矛盾）

- `ROOT-SUKISU.md:3`：`设备：Xiaomi Civi 4 Pro（24053PY09C / chenfeng / SM8635）`。
- `scripts/root-doc.sh:18` 内嵌同一行（生成该文档的脚本）。
- `build-logs/push-scan.log:72-76`：虽在 `build-logs/`，内容直接摘录了 `context-from-phone/conversation.json` 中包含设备序列号和对话内容的多行文本；该文件已被 Git 跟踪（提交 `498e8be`）。
- README 声明本仓库“不含手机侧对话转录”，P0-8 第 14/29 条也认为当前树已脱敏；实际并未完全清理。至少需要在当前树上删除/替换这些行（历史改写是否执行另行决定），并在 `scripts/push-scan.sh` 的扫描范围里排除或替换 `build-logs/push-scan.log` 自身。

### P2-17 过期/误导性脚本与配置

| 位置 | 问题 |
|---|---|
| `chenfeng-handoff/make-chenfeng-adt.py` | 第 38 行 `import d22ap_identity`，工作区不存在该模块（已全盘搜索无结果）→ 直接 ImportError；第 48-49 行默认 DRAM `0x80000000+0x380000000`、第 249 行 `random-seed` 64 B，与当前 `0x8c0000000+8 GiB`、256 B 种子不一致；第 19-24 行身份写 iPhone X/D22AP，与当前 iPhone17,1/d93ap 目标冲突；第 173 行 `cluster-type` 文档写 1 字节 `'E'/'P'`，代码却写 `<I` 四字节 0。应删除或移入 `legacy/` 并加醒目说明，当前生成器是 fork 的 `scripts/unixnu/devicetree.py`。 |
| `twrp-device-tree/twrp_chenfeng.mk` | 仍是 SM8650 模板：`DEVICE_PATH := device/xiaomi/sm8650`、`PRODUCT_DEVICE := sm8650`、`PRODUCT_MODEL := sm8650`；复制的 `prebuilts/chenfeng` 目录在仓库中不存在（只有 aurora/houji/shennong）。 |
| `twrp-device-tree/Android.mk:19` | 设备过滤列表写的是 `chengfeng`（多一个 g），没有 `chenfeng`，导致 `TARGET_DEVICE=chenfeng` 时子目录 makefile 被跳过。 |
| `twrp-device-tree/BoardConfig.mk:62-64` | `TARGET_BOARD_PLATFORM := xiaomi_sm8650`、`adreno750`，对应 SM8650 而非 chenfeng 的 SM8635。 |
| `chenfeng-mu/.../chenfeng.dsc`、`chenfeng.fdf:98` | ACPI 表仍引用 `peridot/AcpiTables.inf`（注释已标 TODO）；属同 SoC 借用，但并非 chenfeng 自有表。 |
| `device-repos/UniXNU-chenfeng27/board.toml` | `[kernel].config_fragments` 默认仍写 `os:configs/ipados.config`（依赖 `[os_overrides."ios-27.0.1-24A446".kernel]` 覆盖成 `ios.config`，若有新 profile 或直接读取默认字段容易踩坑）；`[userdata]` 的 `first_lba/last_lba` 仍为 0 占位（文档已声明，禁止用于分区操作）。 |
| `chenfeng-handoff/DarwinBootPkg/Driver/DarwinBoot.c:1158-1192` | 当前最小首屏 ADT 没有 `darwinboot-memory-excluded`，因此走 `AllocateWindow()` 的整块 8 GiB 连续分配路径；若最终 UEFI 图中没有连续 8 GiB 的 ConventionalMemory 会直接 `NO WINDOW`。代码本身有 `DiagDraw` 提示，但首屏 ADT（`out/firstboot/kernel.macho.adt`）与 `check_adt_memory.py` 的门禁都未覆盖“真实加载阶段是否存在该连续块”。 |

### P2-18 仓库噪声与一次性脚本风险

- 1,583 个跟踪的 sh/py/ps1 中有 **1,450 个**含硬编码本机路径（`/home/sx`、`/mnt/e/新建文件夹 (2)`、`C:\Users\25092` 等）；`scripts/` 下 1,297 个 `.sh` 中 1,192 个在前 40 行没有 `set -e`。很多脚本直接 `exec > 固定日志`，失败退出码被吞（`adt-generate.sh` 即一例）。
- 发现多处 `rm -rf "$VAR"` 之前没有对 `VAR` 做非空/前缀断言（如 `scripts/collect.sh:16` 的 `$PKG`、`scripts/copy-pkg.sh:6` 的 `$DST`、`scripts/patch-series.sh:10` 的 `$REPO`）。当前这些变量由脚本内常量赋值，不会立即触发，但一旦被改成参数/环境变量就很危险。建议归档一次性脚本到 `scripts/archive/`，对保留的入口脚本统一 `set -euo pipefail`、路径断言与变量校验。
- 两个 `bash -n` 失败脚本（`scripts/status-165.sh`、`scripts/uefi-inventory.sh`）仍留在跟踪树中。

### P2-19 文档/状态记录与磁盘事实不一致（除 P0-1 的摘要外）

- `STATUS.md` 第 195 节、`device-repos/UniXNU-chenfeng27/porting.toml:54-60` 的第一屏产物字段（vendor_boot 摘要 `bf819d63…`、toml 510 B 等）与当前磁盘 `51a1764e…`/旧四件套不符；`build-logs/p0-1/REPORT.md` 已做过溯源，但 STATUS/porting 未回写更正。
- `build-logs/firstboot/README-firstboot.md:7-10,37-42` 的输入清单（93,634,560 B 内核、原始 StaticTrustCache、FAT `-s 8`）已落后于 93,683,712 B 内核与 P09A 候选；按该 README 复现会重新产出与 P0-1 相同的问题镜像。
- `ios27/config-check/resolved.config` 是 `check_board.py` 的配置烟测产物，把参考 `ipados.config` 复制成 `ios.config`（`check_board.py:54`）；而真实 iPhone profile 的 `configs/ios.config` 只有一行 `CONFIG_XNU_NATIVE_CS_HASH_CACHE=y`（由 `os_overrides` 生效）。两者不是同一配置，`check_board.py` 的“passed”不能代表 iPhone 配置检查通过。

### P2-20 `fit` 类补充：尚未证实但需在真机前验证的点

- `check_loader_layout.py` 只证明 MR3 的 8 GiB 窗口内“没有 Android 保留区/空洞”，不证明 UEFI 在 `AllocateWindow` 时真的交出连续 8 GiB；`check_display.py` 只证明帧缓冲地址与 Mu 静态表/DSC/GOP 源码一致，不证明 XNU `PE_create_console` 实际接收 `Video[]`（依赖 DarwinBoot `ReadBootVideo` + boot_args 布局，`handoff.cpp` 的静态断言与 `LoaderInputs.h` 已对齐）。
- NativeUfs 的 panic/清理路径（`gHostPanic`、无锁 panic 槽位、`adopt` 路径）只经过主机测试/静态审阅，未做真机或 QEMU 全路径验证；`native-ufs-irqtest`、`native-ufs-dpu-*`、`adoptAndRead` 等大量 boot-arg 诊断分支仍编在驱动里，建议生产构建用宏隔离。

## 5. 做得好的部分（本轮验证通过）

- `ios27/` 的 34 项单元测试全部通过；对新发现的 loader layout 上界与刷新脚本 assert 问题之外，主流校验器（`check_selection`、`check_ci_identity`、`check_adt_memory`、`check_mr2`、`check_mr3`、`check_display`、`check_root_memory`、`check_android_memory` 等）都有固定输入摘要、拒绝路径测试和明确的“不证明启动”声明。
- `diagnostics/p09a/check.py` + `gate.c` 的 ADT×TrustCache 四组合与额外 5 个反例设计合理，固定了输入/输出摘要并会在结束时复核输入未被改动；`REPORT.md` 对“仅验证文件读入后的配对”的边界写得清楚。注意 `compile_gate()` 按源码字面量切片，`DarwinBoot.c` 重命名/重排后会直接失败（安全但脆弱）。
- `DarwinBoot` 的 `ParseKernelHeader`/`AdtNode`/`PackedRamdisk.h` 对长度、对齐、重叠、重复属性的检查总体严格；`MemoryReview.inc`/`MemoryEdges.inc` 先校验内存图边界/重叠再统计，且不把反汇编/静态地址当运行时证据。
- `chenfeng-mu` 的 `MemoryMapLib.c`、`ConfigurationMapLib.c` 无表内重叠/重复；Mu `SimpleFbDxe` 的帧缓冲基址与尺寸计算和 `check_display.py` 的常量一致（`Display_Reserved.Address`、`Width*Height*(Depth/8)=13,596,000`）。
- `vendor_boot.py`（fork）的解析/重打包逻辑与 `out/vendor_boot-chenfeng-p07-fat96.img` 的实际头字段一致，可作为修复 P0-1 的可靠基础。

## 5.1 2026-12-15 修复记录（本轮已修改的明显错误）

以下问题已直接修复，未改动任何镜像/二进制，也未提交 Git：

| 位置 | 修复 |
|---|---|
| `chenfeng-m1/NativeUfs/SmmuTakeover.h` | S2CR 按 `TYPE=[17:16]`、`CBNDX=[7:0]` 统一解码；只接管已指向候选 bank 的翻译映射，不再中途改写候选 bank；冲突扫描与顺序无关；`ownBank` 也受状态检查约束；`configureUfsSmmu` 对已接管 bank 只写仍不一致的寄存器（二次配置零写入，拒绝前不发布 SMR）。`tests/SmmuTakeover.cpp` 全部断言通过 |
| `chenfeng-m1/NativeUfs/tests/RootCommandsBridge.cpp` | 补 `kIOReturnUnsupported=0xe00002c7`；`ChenfengM1`、`RootCommands` 测试恢复编译并通过（Bridge 目标文件可编译） |
| `chenfeng-m1/NativeUfs/tests/RootWindowRead.cpp` | `count` 初始化列表显式 `uint64_t`；GCC/Clang 均可编译，测试通过 |
| `chenfeng-m1/NativeUfs/UfsAccessFlags.h`（新增）、`RootCommands.h`、`RootQueue.h`、`NativeUfs.cpp` | `native-ufs-nois` 下跳过 `IS(0x20)` 的读写（hostIssue/hostClearUcd/hostCheckAdopt/hostStopQueue/hostStartQueue/hostInterrupt） |
| `chenfeng-m1/NativeUfs/NativeUfs.cpp` | `native-ufs-smmu-skip` 时保持控制器寻址上限，不再把 `gDmaLimit` 置 0；`adoptAndRead()` 要求 `native-ufs-dma-bias` 并用 `fwList + bias` 映射 CPU 物理页，总线地址仍用于描述符 |
| `chenfeng-mu/.../Diag/ChenfengDiagDxe.c` | 读取 HOB 数据前检查长度；`End<=Start` 拒绝；initrd 不足 16 字节不读；bootargs 复制到 129 字节缓冲并截断输出 |
| `chenfeng-mu/.../DeviceBuild.py` | `os.path.splitext(f)[1]` 修正元组比较 bug |
| `ios27/check_loader_layout.py` | 删除死代码；补充 `physBase+memSize`/`memSizeActual <= dram_end` 检查（注意：现有 `loader-layout.json` 会因此被正确拒绝，见 P1-11） |
| `ios27/refresh_hardware_reference.py` | `assert` 改为显式 `ValueError`；按节点名+属性白名单校验 |
| `ios27/derive_prelink_policy.py` | 解析严格化：坏行/负计数/重复站点直接报错 |
| `ios27/check_fileset.py`、`ios27/check_mr3.py` | 补命令区长度检查；无相交保留区时给出明确错误而不是空 `min()` |
| `diagnostics/p08/host_replay.c` | `packed_len/logical` 校验、`malloc` 判空、几何溢出处理、`fwrite/fclose` 结果检查 |
| `device-repos/UniXNU-chenfeng27/scripts/prelink-logged.py` | load command 长度/边界与标识名 NUL 搜索范围检查 |
| `scripts/status-165.sh`、`scripts/uefi-inventory.sh` | 修复两处 `bash -n` 语法错误（缺 `python3 - <<'PY'`、未引用 `>`） |
| `scripts/validate-trustcache.py`、`scripts/verify-vendor-boot.py` | 短文件先判长度；vendor_boot v4 头字段偏移/表位置/表项布局按实际格式修正 |
| `scripts/adt-generate.sh` | 加 `set -euo pipefail`，失败不再打印 DONE；验证节点改从 `hardware.dtb` 读取 FDT，ADT 用内置 `chosen()` 解析 |
| `scripts/restore-android.ps1` | 默认仅预览；必须 `-Commit` 才执行；清数据改为显式 `-WipeData`（不再默认）；每一步检查退出码失败即停；多设备/启动超时区分退出码；只写已确认的 stock 文件 |
| `scripts/run-image.ps1` | 每次 `fastboot flash/boot` 检查退出码，写失败即停且 `-NoBoot` 不再误报成功 |
| `Start-DeepSeek.py`、`Start-DeepSeek.cmd` | 配置校验改为与期望配置严格相等；`.cmd` 缺 Python 分支不再落入 `:failed` |
| `twrp-device-tree/Android.mk` | `chengfeng` 拼写改为 `chenfeng` |

修复后复验：`ios27` 34 项单元测试通过；152 个 Python 文件 AST 通过；1,420 个跟踪 `.sh` 的 `bash -n` **0 失败**；12 个 `.ps1` 解析通过；NativeUfs 可独立运行的 9 个测试全部通过（`RootCommandsArm64` 仍缺 `RootHardwareExtracted.h`，`RootPathBridge`/`VerifiedTableCache` 仍缺外部 `verified_root.h`）；`diagnostics/p08/check.sh` 主机检查通过。`build-logs/push/final3.log` 的修改是本轮开始前已有的工作树状态，未触碰。

## 6. 建议处理顺序（与 P0-8 计划对齐）

1. **立刻**：把 `restore-android.ps1`、`run-image.ps1` 标记为停用并用带 `-Commit`、逐步检查退出码、设备/槽位/摘要预检的替代脚本替换；清理 `ROOT-SUKISU.md`、`scripts/root-doc.sh`、`build-logs/push-scan.log` 的序列号/对话摘录。
2. **P0-9 交付前**：用 P09A 候选 ADT/bundle + 正确 FAT32 几何（建议沿用已验证的 96 MiB / SPC=2 / 97,526 簇，或按 `check-fat.py` 选 2 KiB 簇 FAT16）重打首屏 `vendor_boot`，把 `check-fat.py` 纳入打包流程，并同步所有记录摘要；在此之前不要把当前 `out/vendor_boot-chenfeng27-firstboot.img` 刷入手机。
3. **NativeUfs**：先修 P0-4（SMMU planner）与 P0-5（adoptAndRead bias），再修 P1-6/7/8 并让全部主机测试恢复可编译/可运行；这些完成并通过前，不推进实机 UFS 存储接管。
4. **门禁加固**：`check_loader_layout.py` 增加 `physBase+memSize*` 上界与全保留区求交；`refresh_hardware_reference.py` 去掉 `assert` 并精确白名单；`derive_prelink_policy.py`/`prelink-logged.py` 对畸形记录和缺失 required 分支 fail-closed；旧 `adt-generate.sh`/`firstboot-package2.sh`/`verify-vendor-boot.py`/`validate-trustcache.py` 标记为历史或直接修正。
5. **收尾**：清理 TWRP/旧 ADT 生成器等过期模板，归档 1,000+ 一次性脚本，统一脚本入口的 `set -euo pipefail`，更新 STATUS/README-firstboot/porting.toml 与磁盘实际摘要。
