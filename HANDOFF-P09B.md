# chenfeng27 代码复核与交接 · 2026-12-15

**接手先做 P0-9B.1 的离线内存布局验证。P0-9C 暂停。** 用户明确要求暂不操作手机。设备是否接入、所在模式、当前槽位和分区内容均未知。不要连接、枚举、重启、刷写或运行恢复脚本。保留现有内核、压缩区、固件及原件，不上传二进制。本文只记录本地代码、离线复测和已存档的历史真机结果。

目标为小米 Civi 4 Pro（chenfeng / SM8635）运行 iPhone17,1、d93ap、iOS 27.0.1（24A446）。**真机最远到 DarwinBoot 第 13 步。** 新 ADT 和 TrustCache 已在候选镜像内成对验证。真机尚未证明进入第 14 步、取得内存、退出固件或执行 XNU。

[复跑附录](HANDOFF-P09B-CHECKS.md) · [状态索引](STATUS.md) · [P0-9A 配对](diagnostics/p09a/REPORT.md) · [P0-9B 成品](diagnostics/p09b/REPORT.md)

## 1. 真机证据与已经排除的方向

| 阶段 | 可复核的现象 | 对后续的约束 |
|---|---|---|
| P0-6A1 / 6C | 60602、60603 图形页出现，`k=1`。旧卷 BlockIO 正常，6 个 SFS 卷均未读到配置。见 [6C 记录](build-logs/p0-6c/DEVICE-RESULT.md) | 确实消费了按键。照片无法证明 diag3–5 都因残键退出，也不能用它测量实际停留时间。 |
| [P0-7 实机](build-logs/p0-7/DEVICE-RESULT.md) | 同一 60603 下 FAT32 数据簇 22,966 → 97,526，LastBlock 196607，7 个卷，`V1 R OK bytes=469`，`external apply=OK ent=1` | RAM 卷和外部 TOML 已通。Self 仍为 SFS 不支持，之后从 RAM 卷成功。V2 以后显示 `-` 表示未继续尝试。无需继续改 FAT 或按键页。 |
| [P0-8 实机](build-logs/p0-8/DEVICE-RESULT.md) | 照片 `1797212700532.jpg` 可见 `KEY 7 S=0000 U=000D`、`07 CALL LOADER`、08–13，最后为 `READ TRUSTCACHE` 和 `boot refused: Compromised Data; firmware retained` | 这次回车已生效，已读内核、解析内核和初读 ADT。[失败路径](chenfeng-handoff/DarwinBootPkg/Driver/DarwinBoot.c#L1455) 打印拒绝信息后执行 `CpuDeadLoop()`，可解释停屏。没有 14/15 或内核执行证据。 |

[P0-7 写入日志](build-logs/p0-7/device-20261214-091642.log) 仅证明当时写入过 A 槽。[P0-8 启动日志](build-logs/p0-8/boot-20261214-094346.log) 对应临时引导。早期“仍为 stockbase”和“保留 CFUM”记录均不能用作当前设备状态。

### 阶段 13 的失败范围

[60801 标记位置](diagnostics/p08/60801.patch) 和 [基线代码](chenfeng-handoff/DarwinBootPkg/Driver/DarwinBoot.c#L1099) 表明，标记在读取前绘制。旧 ADT 缺 `/chosen/memory-map/TrustCache`，如果文件读入成功会先因缺槽拒绝。即使补槽，旧的 91,753 字节 IM4P/trst 也不符合加载器要求的集合结构。该范围还包括附加文件与策略检查，照片无法区分具体返回行。`Compromised Data` 本身不能证明文件遭篡改。

下面是本次从最终镜像回读后复跑的结果。测试使用 [C 适配程序](diagnostics/p09a/gate.c) 和 60801 对应的实际解析、配对分支，起点为文件已读入内存。

| ADT 来源 | TrustCache 来源 | 返回分类 |
|---|---|---|
| P0-7 | P0-7 | `NO_SLOT` |
| P0-7 | P0-9B | `NO_SLOT` |
| P0-9B | P0-7 | `INVALID_BUNDLE` |
| P0-9B | P0-9B | `ACCEPT` |

新 ADT 为 10,604 字节，槽位偏移 9,128，初值为 16 个零字节。新集合为 91,736 字节，内部原模块 91,728 字节、3,821 条，保留原内容。P0-9A 的两轮各 9 项结果见原报告。本轮独立复跑了上表四组。未验证真机文件读取、完整信任链或 AVB。保留原厂 vbmeta 字节不能证明新内容的签名有效。

## 2. 本地成品与身份

只按完整路径和 SHA-256 区分。`out/` 下有同名旧文件，其他机器可能没有本地成品。原件缺失或摘要不符时先查来源，不能按文件名自动替换。

| 用途 | 路径 | SHA-256 |
|---|---|---|
| P0-9B 唯一已核对候选，100,663,296 字节 | `out/p09b-jk_wxey4/vendor_boot-chenfeng-p09b.img` | `d3d13fe632feccaa636abf757cf17bebfbd349319d6c1e36f48b4adafe7ebf66` |
| 配套 Mu BUILD 60801 | `out/Mu-chenfeng-p08-keys.img` | `fa1cea749bc8cd3ac772b47aac70d32587bd8be54f24ec9330c2a4706ba953a0` |
| P0-7 历史对照 | `out/vendor_boot-chenfeng-p07-fat96.img` | `2cb62ec6708dbcdafeb48e287eff9cd077ee3ed8e7db27d4427f82eee983db11` |
| 原厂参考 | `C:\cf\restore\vendor_boot-stock.img` | `0bf4a80a28ee09168bcc5b99d56c07d0372dd6e2a1167b55f88a4950acecfdab` |

[首轮输入清单](out/p09a-0hh8dkb6/manifest.json) 和 [成品清单](out/p09b-jk_wxey4/manifest.json) 保存了路径、打包工具和四文件摘要。下表路径相对解压 FAT 的 `EFI/UniXNU/`。

| 文件 | 变动 | SHA-256 |
|---|---|---|
| `kernel.macho` | 延用预链接产物，93,683,712 字节 | `170b7605cc7b96889707363df0a7f98b1a9a781312a76ca6410d30596cccc8b5` |
| `unixnu.toml` | 延用 469 字节单入口配置 | `e7bb96c7e8644535f267f7900645f4599ecf47de086445ca20931bf3b18d1858` |
| `kernel.macho.adt` | 补 TrustCache 槽 | `e2a0a0077a9ccf2baa76cc1143cbfbd4271f2e89fc2068e82e5a90dd1ed7f9e4` |
| `kernel.macho.trustcache` | 封装集合 | `d716524c9b09ac7f90aeef97b48f36509c51b3c58ef27d289b90475e12b932d7` |

`out/vendor_boot-chenfeng27-firstboot.img` 当前摘要前缀 `51a1764e`，历史 STATUS 第 195 节 和板仓 `porting.toml` 记录 `bf819d63`。该文件与候选路径、身份均不同，排除使用。`out/firstboot/kernel.macho` 则已单独核对为表中内核。

## 3. 内存检查的两组输入与不同结论

**旧 8 GiB 模型确实越界 16 KiB。当前候选走 256 MiB 默认分支，使用历史地址演算可以放下，实际分配位置仍未知。**

1. [旧布局检查器](ios27/check_loader_layout.py#L27) 采用 MR3 的 8 GiB 窗口，把内核偏移加到起点，要求窗口等于 DRAM 大小。当前代码在临时输出目录复跑得到 `physBase + memSize exceeds the ADT dram range`。`0xac0004000 - 0xac0000000 = 0x4000`。缓存 `loader-layout.json` 的 PASS 对应 `f6d5ec21…`、93,634,560 字节的另一版内核。这个脚本还以段跨度估算顶部，遗漏参数、树、集合及对齐。
2. 候选 ADT 的 `/chosen` 给出 `dram-base=0x8c0000000`、`dram-size=0x200000000`，未带 `darwinboot-memory-size` 或 `darwinboot-memory-excluded`。根据 [默认常量](chenfeng-handoff/DarwinBootPkg/Driver/DarwinBoot.c#L26)、[回退条件](chenfeng-handoff/DarwinBootPkg/Driver/DarwinBoot.c#L1088) 和 [分配分支](chenfeng-handoff/DarwinBootPkg/Driver/DarwinBoot.c#L1151)，60801 将选择 `0x10000000` 的固定窗口。`MemorySize` 与 `MemorySizeActual` 均取窗口大小，`TopOfKernelData` 取 `Address + Used`。
3. 对齐后的真实布局用 [主机提取器](ios27/check_loader_header.py#L47) 和 [PlaceImage](chenfeng-handoff/DarwinBootPkg/Driver/DarwinBoot.c#L652) 复算。只在临时测试桩加入集合长度，其他附加载荷为零。用菜单前 MR3 的描述符起点 `0x8c0000000` 作**示例**，和本次实际内核、树、集合配对，结果如下。

| 项目 | 离线结果 |
|---|---|
| 解析内核 | 10 段，Base `0xfffffff007004000`，Entry `0xfffffff00ad82488` |
| 示例物理窗口，右端不含 | `[0x8c0004000, 0x8d0004000)` |
| Args / Tree / TrustCache | `0x8c595c000` / `0x8c595d000` / `0x8c5960000` |
| Used / TopOfKernelData | `0x5974000` / `0x8c5978000`，满足 `Used <= WindowSize - 2 MiB` |

[AllocateWindow](chenfeng-handoff/DarwinBootPkg/Driver/DarwinBoot.c#L554) 按运行时 EFI 描述符尝试分配，未按本例限定到 ADT 声明区间。前置菜单、读文件与分配均会改变内存图。必须分别验证真实地址与保留区、256 MiB 是否足以继续启动、XNU 对内存字段的实际要求。另有 [ReadBootVideo](chenfeng-handoff/DarwinBootPkg/Driver/DarwinBoot.c#L73) 在无 GOP 时可成功返回全零视频字段。即使进入 15，也不能据此确认内核有画面。

## 4. 代码复核范围与工作区状态

2026-12-15 写交接文档前盘点。主仓 `HEAD` 和本地缓存 `origin/main` 均为 `b92690bc35ca390252ffec057fb2a9ca71c47996`，未联网刷新。4,023 个已跟踪文件，其中 2,425 个在 `build-logs/`。另有 36 个未忽略、未跟踪文件。25 个已跟踪文件有修改，其中 24 个为代码或配置，另一个是 `build-logs/push/final3.log`。

按常见源文件、脚本、补丁和配置后缀统计，主仓 1,747 个候选，含 226 个归档目录文件，另三个板仓 26 个。已盘点 Git 文件清单，检查当前变更、未跟踪有效源码、主路径和高风险分支，按语言批量解析并跑可用的离线测试。未逐行证明每个历史脚本和外部依赖，未执行全量脚本、整机固件重建、在线 CI、启动器或真机测试。脚本语法通过不保证实际调用安全。

| 源码范围 | 快照及复现注意事项 |
|---|---|
| 主仓 | `chenfeng-m1/NativeUfs/UfsAccessFlags.h` 已被 `RootQueue.h`、`RootCommands.h` 包含，仍未跟踪。`diagnostics/p09a/{check.py,gate.c,REPORT.md}` 和 `diagnostics/p09b/{pack.py,REPORT.md}` 也未跟踪。只拷 `git diff` 会遗漏。 |
| `device-repos/` 三个独立仓 | `UniXNU-chenfeng27` 为 `a108e04d`，有 `scripts/prelink-logged.py` 的 Mach-O 边界调整。`UniXNU-chenfeng27-probe` 为 `f8f3ade4`、`UniXNU-sm8635-common` 为 `d7b53b92`，后两者工作区干净。主仓提交不包含这些仓的修改。 |
| WSL 运行源码 | `~/UniXNU` 为 `ac309948`，子模块 `drivers/DarwinBoot` 为 `59fcf5d4`，其 C 和 INF 均有修改。`~/UniXNU-fork` 为 `9e4097e4e5b88fae1b818a27cfa5014da3ae4699`，无已跟踪差异。`~/mu-silicium` 为 `f00902f7`，SEC 和 `Mu_Basecore`（`b4c49a7f`）有本地改动。保留各目录现场。 |
| 60801 可复核来源 | [check.sh](diagnostics/p08/check.sh) 从 `~/UniXNU` 的 `0ae5817064e64896e2bdb1b73ec5bbce6d7d68ff` 导出 package，叠加主仓 `chenfeng-handoff/DarwinBootPkg` 和 [60801.patch](diagnostics/p08/60801.patch)，校验 [18 个文件](diagnostics/p08/60801.sha256)。不能把当前外部子模块或所有工作区修改当作已装入 60801。 |
| 内核来源 | 板仓记录私有构建 `49175241607`。本地 XNU 源 `ac9718fb` 对应配置 `12377.121.6`，目标 fileset 的版本串包含 `Darwin 27 / xnu-13432.2.10~2 / RELEASE_ARM64_T8140`。分别追踪源码、原 IPSW 的 KernelCache 与 CI 预链接内核。版本串差异本身无法判定 ABI 是否兼容。 |

### 本轮离线结果

| 项目 | 原样运行 | 结论或对照 |
|---|---|---|
| 脚本和配置静态解析 | **通过** | 主仓与三板仓合计 Bash 1,434、Python AST 164、PowerShell 12、JSON 34、TOML 19。`status-165.sh` 与 `uefi-inventory.sh` 原语法问题已消失。源文件范围与摘要见[附录 D](HANDOFF-P09B-CHECKS.md)。 |
| 显示配置 | **静态一致** | [check_display.py](ios27/check_display.py) 核对 PCD 与 DTS，基址 `0xe3940000`、1236 × 2750、32 位、行跨度 4,944 字节。未测运行时 GOP 和 XNU 控制台。 |
| `ios27` | **34/34 通过** | 另跑 `check_selection.py`，默认选择 iPhone17,1/d93ap，iPad17,3 对照及 3 个负例符合预期。单测不包含下面两项严格流程的完整验证。 |
| 严格身份、ADT 基线 | **两项均失败** | 分别为新增 prelink 字段和旧 UniXNU 提交。临时诊断对照见第 5 节。 |
| 旧 8 GiB 模型 | **失败** | 保留 16 KiB 越界反例。候选 256 MiB 示例另测通过，见第 3 节。 |
| 60801 主机复现 | **通过** | 18 项源码摘要，菜单 13 项、卷测试、页面 26 项、格式化 15 项。仍有执行位差异和 NULL 重定义警告。 |
| P0-9B 既有成品 | **通过** | P0-7 和候选各回放 96 块，均 0 失败。候选两种解码结果一致，`fsck.fat -n`、四文件摘要和四组配对均通过。未重新打包。 |
| NativeUfs 主机 | **10/10 通过** | GCC 15.2、ASan + UBSan、VerifiedRoot 和 OpenSSL。另用 `--compiler g++` 跑 legacy descriptors，14 项通过。本机 Clang 21 的 ASan 依赖不齐。 |
| 两项 QEMU 流程 | **原样均编译失败** | 临时副本完成适配后，两项 QEMU 10.2.1 模拟均通过。没有修改原测试代码，详见第 5 节。 |
| `git diff --check` | **有历史告警** | 交接前 `Start-DeepSeek.cmd:11`、`ios27/check_fileset.py:14` 的行尾空白或 CRLF 差异，单独规范化，避免混入功能补丁。 |

本轮 `diagnostics/p08/host_replay.c` 摘要前缀 `10c6e285`，重编回放器为 `3eb51a84…`，原成品清单为 `6483b697…`。回放器已变，候选整包、解压后 FAT 与配对结果均吻合。旧清单保留原样。不要将“结果相同”写成“可执行文件逐字节复现”。

## 5. 未解决问题与处理优先级

下列为当前工作区结论。`CODE-REVIEW-ALL.md`、`CODE-REVIEW-P08.md` 和 STATUS 第 197 节保留为历史记录。旧报告中的 FAT 问题、恢复默认行为、退出码及部分测试问题已经发生变化。

### P0 · 设备数据与复现

- **两个同名恢复脚本已经分叉。** `C:\cf\restore\restore-android.ps1`（`2c5860ba…`）旧副本默认写双槽和 misc 并清数据。[仓库脚本](scripts/restore-android.ps1#L61)（`b8565274…`）默认预览，清数据需显式选择，已检查退出码。但提交执行仍写双槽和 misc，明确忽略 `-Slot`。两者均不能用于单槽回退。原厂文件在磁盘上不代表有合适的回退流程。
- [run-image.ps1](scripts/run-image.ps1) 已加强失败退出处理，仍有旧默认镜像、发现 Android 后自动重启、缺少唯一设备与产品、槽位、输入摘要绑定的问题。`C:\cf\uefi.img` 摘要前缀 `26b8576f`，不能代替指定的 60801。禁止以运行脚本的方式探测状态。
- **打包输入易混用。** [pack.py](diagnostics/p09b/pack.py#L16) 锁定首轮 P0-9A 目录和清单。重跑 [check.py](diagnostics/p09a/check.py) 会生成新目录及新的随机种子，不会自动成为打包输入。应显式指定经核对的清单与哈希，并拒绝错配。旧 `diagnostics/p08/pack.py`、`inspect13.py` 只保留作 P0-7 和阶段 13 反例。候选只用第 2 节成品回读。
- **内存与执行证据仍缺失。** 见第 3 节。任何情况下都保留边界和信任缓存校验。不能用复写旧 PASS、去掉断言或改变内核来掩盖输入不一致。

### P1 · 构建、解析与诊断

| 位置 | 本轮发现 | 处理与验收 |
|---|---|---|
| [check_iphone.py](ios27/check_iphone.py#L30) | 严格 prelink 比较只接受 `kernel` 和 `kernelcache_sha256`。当前配置另有 `roots`、`extra_args`、`tool`、`regression_policy`，触发 `kernel identity or prelink settings changed`。 | 逐项绑定工具、参数、策略和哈希。正例通过，错产品、错工具、错参数、错摘要和多余字段都要拒绝。禁止把 `diagnostic_identity` 的字段投影当作严格通过。 |
| [check_adt_memory.py](ios27/check_adt_memory.py) 和 [check_sm8635.py](ios27/check_sm8635.py#L13) | 旧参考报告要 `89ce9fe0…`，当前 fork 是 `9e4097e4…`。同进程连续运行还会缓存已删除的临时 CLI 路径。 | 单独进程、临时目录重建参考并审差异。实测诊断模式下 DTB 与旧参考逐字节一致，81 项补丁，CPU0、intc/timer、UFS 禁用，负例与 ADT 对照通过。需修缓存、复核版本后再更新正式基线。 |
| [derive_prelink_policy.py](ios27/derive_prelink_policy.py#L33) | CI 样本 1,537 个站点、0 个分支与策略匹配。但构造 `0xZZ` 以及声明 1 个分支而实际为 0 的输入仍能解析。 | 检查完整十六进制地址、数值范围及声明总数。解析器和策略比较分别加反例。 |
| [refresh_hardware_reference.py](ios27/refresh_hardware_reference.py) | 已用显式异常替代部分断言，仍按叶节点名匹配，变更属性仅取 after，存在同名路径和漏查删除风险。 | 对完整节点路径及前后属性并集逐项验证，拒绝意外删除，禁止直接覆盖正式参考。 |
| [check_fileset.py](ios27/check_fileset.py) 和 [check_loader_header.py](ios27/check_loader_header.py) | 前者在验证 `LC_FILESET_ENTRY` 的固定头长度之前读取 `+24` 字段。后者对截短的命令直接解包。两者均可能抛出底层异常，前者还可能跨到下一条命令取值。 | 补短命令、越界名称、无终止符、错误成员偏移和重复成员反例。与独立板仓 `prelink-logged.py` 同步校验语义。 |
| `scripts/` 旧打包脚本 | `adt-generate.sh` 的临时生成可运行，默认仍缺 TrustCache 槽。`firstboot-package2.sh` 读取另一路径，沿用原始 TC 和旧簇几何。`unwrap-trustcache.py` 只输出模块，`trust-bundle-durable.sh` 固定旧 20H392。 | 标记历史用途，改用已验证的配对流程。`validate-trustcache.py` 已补最短长度检查，`verify-vendor-boot.py` 已修关键偏移，但硬编码旧路径及打印对比仍不足以验收新镜像。 |
| [ChenfengDiagDxe.c](chenfeng-mu/Platforms/Xiaomi/chenfengPkg/Diag/ChenfengDiagDxe.c) | HOB 长度、initrd 首字节读取和 bootargs 限长已有改善。指针落在可读物理范围内仍缺独立证明。 | 对短 HOB、截断属性、端点溢出与范围外地址做主机反例，验证后才解引用。 |
| [60801.patch](diagnostics/p08/60801.patch) | 约 1355 行诊断协议复制前缺版本与可用长度检查。1656–1687 行设备错误也可解除按键阻塞。计时按名义 Stall 累加。TOML 应用状态有多处判定，V+ 仅保留最后一项溢出。 | 老布局不跨版复制，只有 `EFI_NOT_READY` 认定无键，改测单调时钟与慢绘制。统一首错记录。当前未见同一镜像内协议错配，先保留 60801 作对照。 |

### 独立支线与仓库维护

- **构建配置不能相互替代。** `chenfeng-mu/configs/chenfeng_defconfig` 的加密初始化方式为 `prelinked`。板仓 `configs/chenfeng27_defconfig` 用 `source`，且启用 chained fixups。两者均未启用 NativeUfs。保留构建时选择的仓库与配置路径。`DeviceBuild.py` 已改为比较 `splitext` 的后缀，尚未完整重建 Mu。

- **NativeUfs 属于高风险独立支线，当前不启用。** [SmmuTakeover.h](chenfeng-m1/NativeUfs/SmmuTakeover.h) 的旧映射类型位判断已修正，仍需覆盖超出 128 项时截断扫描、共享 bank 和顺序变化。检查 [NativeUfs.cpp](chenfeng-m1/NativeUfs/NativeUfs.cpp#L457) 的 `adoptAndRead`。已有地址偏移保护，但清零 16 KiB 前仍缺页所有权和保留范围证明。还需核对偏移后 DMA 可达性、跳过 SMMU 时的上限、`recordTransport` 错误路径对 IS 的访问以及 IRQ 与 `gNoIS` 的冲突。先用模拟验证所有失败路径无 MMIO 写入及无内存清零，不能用主机通过替代实机安全性。
- **QEMU 两个入口需要可移植修正。** `tests/RootCommandsBridge.cpp` 和 `RootWindowRead.cpp` 原编译问题已修复。`RootCommandsArm64.cpp` 仍缺 `kIOReturnUnsupported`，`root_path_fixture.py` 仍用 Darwin 的 `-dynamiclib`，Linux 改用 `-shared -fPIC` 后还会因未用函数警告转错误。临时对照补常量、按 Linux 链接、仅将该类警告降级，并给副本显式标记临时来源。正式修复应消除警告、保留来源追踪和严格编译，两个入口在干净环境均须直接通过。
- **TWRP / ACPI / 启动器。** `twrp-device-tree/Android.mk` 拼写已修正，预置目录有跟踪的 CSV，仍有 sm8650 产品与 BoardConfig 配置、peridot ACPI 来源待核对。`Start-DeepSeek.py` 已收紧配置判断，CMD 缺失分支已加停止逻辑。未启动这些程序，也未检查密钥内容。
- **提交卫生。** `build-logs/push-scan.log` 留有 11 处 `conversation.json` 引用。按前 8 KiB 含零字节筛出 48 个已跟踪二进制候选，含目标文件、模型与 ADT。该筛选不等同于敏感信息判定。仅按路径逐项审核源码、测试和脱敏文档，排除原始对话、照片、设备标识、镜像、工具产物和私有日志。不要全量暂存或覆盖其他仓的未提交变更。

## 6. 下一步计划与停止条件

以下是建议顺序。P0-9B.1 是本次新增的离线验证建议。所有真机工作均保持暂停。

1. **P0-9B.1，完善候选布局验证。** 先在 WSL 运行[附录 A、B](HANDOFF-P09B-CHECKS.md)。将临时布局演算整理为 `diagnostics/p09b/` 下的独立测试，输入来自成品回读，直接复用 60801 的解析与 `PlaceImage`。输出输入摘要、字段来源、描述符假设、各区间和保留空间。验收包括旧 8 GiB 反例、默认窗口示例、显式窗口、区间溢出、跨保留区、没有合适描述符、附加文件过大和错配输入。区分“示例可放下”“运行时待证”和“已拒绝”。不重打现有镜像。
2. **构建可追溯性。** 将严格身份校验和 ADT 参考分开修，核对预链接策略及工具来源，独立工作区重跑正负例。保存实际版本、工作区差异、工具链和输出清单。保留旧参考作比较，禁止直接换哈希消除失败。确认新头文件及 P0-9A/B 源码在最小交接清单中。
3. **回退方案只做离线模拟。** 设计仅针对 `vendor_boot_a` 的显式方案，区分回到实验前状态与恢复原厂。先确认回退目标的来源和完整摘要。模拟零设备、多设备、机型或槽位不符、镜像不符、命令失败和超时。验收要求默认无动作，错误立即停止，所有路径都不触碰 B 槽、misc、metadata 和 userdata，无隐式重启。
4. **P0-9C，等待用户明确重新授权。** 之后才可核对真实设备、槽位和回退条件。预期实验仅涉及指定 A 槽候选与临时引导配套 60801。未经授权不执行。若状态与计划不符，停止并重新评估。保持其他变量不变，记录镜像摘要、最后标记、完整报错和照片。
5. **独立维护。** 修复 QEMU 原入口并加入 Linux 回归，补解析负例，再评估诊断遥测改动。UFS、TWRP、多核和新固件不混入 P0-9C 首次验证。

| 后续真机最远标记 | 能确认的进展 | 下一项取证 |
|---|---|---|
| 无外部配置或未到 13 | 未复现既有基线 | 先对照实际载荷摘要、RAM 卷、配置来源和启动项，停止推断 TrustCache 故障。 |
| 仍为 13 | 只能确认进入 13 的范围 | 分开记录读取状态、字节数、槽位、集合判定、GPU addon 和 vroot。保留原有拒绝条件。 |
| 14 VIDEO / MEMORY | 已走出 13，尚未证明视频或内存阶段完成 | 记录 GOP、分配状态、真实地址、窗口、Used 和最终内存参数。 |
| 15 BEFORE MAP 或更远 | 已到获取内存图之前或之后的相应位置 | 分开确认内存图、退出固件和内核首个可观测标记。只有明确的内核执行证据才能报告进入 XNU。 |

## 7. 可复制的下一轮任务

> 先读 HANDOFF-P09B.md 和 HANDOFF-P09B-CHECKS.md。继续 P0-9B.1 的离线测试，基于 SHA-256 前缀 d3d13fe6 的既有成品回读，验证 60801 的默认内存窗口和真实布局，保留 8 GiB 反例。先记录各仓未提交状态，保护首轮清单、原始镜像和内核。不要查询或操作手机，不运行恢复脚本，不上传或触发远程构建。报告原样结果、临时对照、尚未实测的假设和剩余阻塞。
