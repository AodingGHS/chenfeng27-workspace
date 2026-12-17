# chenfeng27 交接手册 · 2026-12-15

**先读[本轮代码复核与下一步计划](HANDOFF-P09B.md)和[离线复跑附录](HANDOFF-P09B-CHECKS.md)。用户要求暂不操作手机，P0-9C 暂停。** 目标仍是小米 Civi 4 Pro（chenfeng，SM8635）运行 iPhone 版 iOS 27.0.1（24A446）。

已取得目标预链接内核。P0-7 实机已读外部配置，P0-8 实机到 13 READ TRUSTCACHE 后拒绝启动。P0-9B 仅通过离线回读和配对检查，尚无 XNU 执行证据。建议先做 P0-9B.1 的候选内存布局验证。

以下第 1–10 节为 2026-12-14 早期快照，保留构建与历史排障背景。阶段结论、镜像和待办以新交接及 [STATUS 第 198 节](STATUS.md) 为准。第 11 节已更新。

## 1. 交接时的判断

| 问题 | 当前结论 | 复核依据 |
|---|---|---|
| SM8635 源还缺吗 | 本地已有本板硬件描述，历史 CI 也取到了对应提交。驱动还不完整 | [feeds.toml](device-repos/UniXNU-chenfeng27/feeds.toml) |
| 曾经全绿吗 | 两次成功的测试各自只覆盖一部分，见第 4 节 | [原始日志](build-logs/ci-macos/run.log) |
| 能直接生成 iPhone 内核吗 | 默认选择 iPadOS，iPhone 配置仅在本地诊断时显式挂载，板级策略绑定另一份缓存 | [身份检查](build-logs/sm8635/ios-27.0.1-24A446/ci-identity.json) |
| 手机上跑过什么 | MR1 到达菜单，MR2 和 MR3 在菜单前输出诊断页 | [MR3 记录](build-logs/sm8635/mr3/README.md) |
| 内存是否够用 | 历史 8 GiB 窗口被一条 9 GiB 描述符覆盖，实际装载和最终交接仍未知 | [回放报告](build-logs/sm8635/ios-27.0.1-24A446/adt-memory.md) |
| 手上有可启动镜像吗 | MR 镜像只做诊断。没有经验证的目标内核、根镜像组合或可交付系统 | [加载器检查](build-logs/sm8635/ios-27.0.1-24A446/loader-header.md) |

[STATUS.md](STATUS.md) 第 170–180 节保留实验顺序。第 180 节更正第 169 节的固件身份。旧交接完整保存在 [CI 历史附录](AI-HANDOFF-CI-history.md)，其中第 3–6 节的编译问题、提交和脚本机制仍可查阅。旧文档中的成功结论、命令与权限记录只供追溯。

## 2. 设备和构建输入

| 字段 | 值 |
|---|---|
| 实机 | Xiaomi Civi 4 Pro，chenfeng，骁龙 8s Gen 3，SM8635，Chiptype 614 |
| 安卓采样时状态 | OS3.0.310.0.WNJCNXM，A 槽，有 Root。当前连接和活动槽未重新确认 |
| 苹果固件身份 | iPhone 16 Pro，产品标识 `iPhone17,1`，设备类 `d93ap`，CPID `0x8140`，BDID `0x0c` |
| 目标配置 | `ios-27.0.1-24A446`，arm64e，固件版本取自 `[ipsw].version` |
| 当前板级默认 | `ios-27.0.1-24A446`（已切到 iPhone 目标；iPad 参考组仍可用 `--os ipados-27.0.1-24A446` 保留） |
| 原厂 iPhone 缓存解析 | Darwin 27.0.0，XNU 13432.2.10 |
| 暂用源码 | Darwin 25.5.0，XNU 12377.121.6，提交 `ac9718fb1af618d5ce8678d0dc6e8a58f252216f` |
| 工具链字段 | `[os].ios_version = "27.0"`，与固件完整版本分开记录。SDK 和 ABI 仍待验证 |

苹果标识用于选择固件及其 BuildIdentity。高通平台的中断控制器、计时器、内存和外设仍按实机描述。不要从苹果设备名推导高通物理地址。

输入链从 [目标定义](ios27/target.toml)、[固件固定值](ios27/iphone-inputs.toml) 到 [本地 iPhone 配置](device-repos/UniXNU-chenfeng27/profiles/os/ios-27.0.1-24A446/profile.toml)。配置选取 KernelCache、DeviceTree、StaticTrustCache 和 Cryptex1,SystemTrustCache。原始清单保存在 `ios27/BuildManifest.plist`，已选身份见 [selected.json](ios27/selected.json)。

本轮从参考构建补入 IOStorageFamily、IOHIDFamily、libplatform、libdispatch、AvailabilityVersions、libpthread 六项来源及固定提交。其版本与历史日志一致，尚无目标 ABI 兼容性结论。预链接输入暂用以下参考路径，必须由下一次实际编译产物确认。

```text
build/xnu/ios-obj/DEVELOPMENT_ARM64_BCM2837/mach.development.bcm2837.unstripped.noctf
```

目录名 BCM2837 来自参考构建。仅凭这个目录名无法判断板级驱动是否适用于 SM8635。

## 3. 工作区和版本边界

Windows 根目录为 `E:\新建文件夹 (2)`，WSL 对应 `/mnt/e/新建文件夹 (2)`。以下目录各自管理版本，复制某个仓库不会自动带走其他仓库和本机日志。

| 仓库 | 本地位置 | 交接基线 | 作用 |
|---|---|---|---|
| AodingGHS/UniXNU | WSL 的 `~/UniXNU-fork` | `fdac5e3` | 构建系统和 macOS 工作流 |
| AodingGHS/UniXNU-sm8635-common | [SoC 仓库](device-repos/UniXNU-sm8635-common/) | `e1bedbd` | 原厂 FDT 衍生硬件描述及补丁 |
| AodingGHS/UniXNU-chenfeng27 | [板仓库](device-repos/UniXNU-chenfeng27/) | `f94c168` | 目标板配置、DTS、脚本、策略 |
| AodingGHS/UniXNU-chenfeng27-probe | `device-repos/UniXNU-chenfeng27-probe` | `f8f3ade` | 旧 SM8550 对照 |
| Mu 固件源码 | WSL 的 `~/mu-silicium` | `f00902f` 为静态分析基线 | EFI 内存表和诊断固件 |

> 上表「交接基线」是交接时刻的快照。四个仓库的 HEAD 此后已前进（fork 加入 iPhone profile、
> 板仓库切换默认 profile、SoC 仓库补齐 UFS/SMMU 描述）；最新 HEAD 见 [STATUS.md](STATUS.md) 末尾各节。

**本地差异要单独保留。** 交接时板仓库 HEAD 为 `f94c168`，README.md 与 iPhone profile.toml 有未提交修改。根目录的 `ios27/`、`scripts/`、`build-logs/` 和本文也要单独保留。切换机器前先核对差异和所需原始输入，避免只克隆远端 main。不要覆盖工作树已有修改。

## 4. 两次成功构建究竟证明了什么

| Run | 硬件来源 | 能证明的范围 |
|---|---|---|
| `49105579917` | SM8550 probe | 替身链路可以走通 |
| `49113161355` | SM8635，`e1bedbdcc8aad41e8e9674b2ead170bf068bdd24` | iPadOS 参考配置完成 arm64e 编译、链接和预链接 |

第二次 run 的 [run.log](build-logs/ci-macos/run.log) 第 680、682 行给出关键证据。下载文件为 `iPad17,1,iPad17,2,iPad17,3,iPad17,4_27.0.1_24A446_Restore.ipsw`，内核输出目录含 `ipados-27.0.1-24A446`。两个系统共用 24A446，版本号相同不能证明目标相同。

[预链接日志](build-logs/green-target.log) 记录 95,698,944 字节的 kernel.macho。当前工作区未找到那次构建的实际内核文件。无法仅凭日志回放其 Mach-O 成员布局。

| 校验对象 | SHA-256 |
|---|---|
| 目标 iPhone 原厂 KernelCache | `fa07057bf34f33af1ec26681ad0c87c13e5aaa548a300740eddb0e92876e5f95` |
| 板级策略绑定的 iPad KernelCache | `38e6d9fa5f789b8228f4617ef4c6d2a3fd8ab564abdc9b62920f1db53fc1780a` |

这两项是输入摘要。日志中的成品 kernel.macho 摘要属于另一类对象。保留 [板级回归策略](device-repos/UniXNU-chenfeng27/package/prelink-regression.json) 原状。历史 1152 个站点源自替身，`required_original_branches` 为空。仅替换摘要、沿用旧站点或放宽检查都不能证明目标通过。

## 5. 新会话如何复现

以下命令从 Windows PowerShell 执行。使用已配置的 WSL 环境，Python 需要支持 tomllib。先运行只读检查，再运行会更新本地 JSON 报告的命令。均无需手机。

```powershell
Set-Location -LiteralPath 'E:\新建文件夹 (2)'
git -C device-repos/UniXNU-chenfeng27 status --short
git -C device-repos/UniXNU-chenfeng27 diff --stat
git -C device-repos/UniXNU-sm8635-common rev-parse HEAD
wsl.exe -e bash -lc 'git -C ~/UniXNU-fork rev-parse HEAD'
wsl.exe -e python3 -B -m unittest discover -s ios27 -p 'test_*.py'
```

交接基线为 25 项 Python 测试通过。若数量变化，先检查测试发现目录和新增测试。若 WSL 找不到依赖，先核对 `~/UniXNU-fork`、`UNIXNU_ROOT`、Python 版本和原始输入。

```powershell
wsl.exe -e python3 -B ios27/check_ci_identity.py
Write-Output $LASTEXITCODE
wsl.exe -e python3 -B ios27/check_adt_memory.py
```

| 检查 | 交接时预期 | 如何解释 |
|---|---|---|
| [check_ci_identity.py](ios27/check_ci_identity.py) | 对默认旧日志返回 1 | 应同时看到 SM8635、native_path、build_inputs 为真，ipsw、profile、policy_matches 为假。异常堆栈或缺文件不能算预期拒绝 |
| [check_adt_memory.py](ios27/check_adt_memory.py) | 脚本可完成，当前补丁数 81 | [adt-memory.json](build-logs/sm8635/ios-27.0.1-24A446/adt-memory.json) 中 strict_profile_passed 和 boot_ready 仍为假 |
| [check_iphone.py](ios27/check_iphone.py) | 原始严格校验仍受板级预链接配置阻塞 | 诊断脚本只在临时副本隔离已知差异，不能把诊断完成当作严格通过 |

旧 [report.json](build-logs/sm8635/ios-27.0.1-24A446/report.json) 中的 80 项是早期快照。最新 81 项指补丁计划核对，未证明目标内核编译成功。保留原始日志，检查新日志时把单次构建的日志路径作为 `check_ci_identity.py` 的位置参数传入。指定其他日志只打印报告，不覆盖默认结果。脚本仍读取本地板配置和策略，须对照该次提交。它始终记录 `prelink_verified=false`。

## 6. 从安卓到 EFI 的内存证据

| 阶段 | 实测或回放结果 | 边界 |
|---|---|---|
| [静态 FDT 与 Mu](build-logs/sm8635/memory.md) | 47 段固定区中 38 段被静态表覆盖，9 段在表外，共 249.875 MiB | 静态表不能代表运行时 EFI 图 |
| [安卓 Root 只读采样](build-logs/sm8635/android-20261214/root-memory.md) | 47 段固定区、11 段动态区，13 个 CMA 池共 548 MiB | 43 MiB Demura 重合已核对，不能重复计入 |
| [MR1](build-logs/sm8635/mr1/README.md) | 照片 1797179018562.jpg 显示 no boot entry found | 未取得 EFI 表 |
| [MR2](build-logs/sm8635/mr2/README.md) | 照片 1797183153803.jpg 中 8 段固定区完全落入 EFI 类型 7，共 249.5 MiB | 含 no-map 73.5 MiB、reusable 176 MiB。HYP 384 KiB 未描述 |
| [MR3](build-logs/sm8635/mr3/README.md) | 照片 1797185314331.jpg 确认历史窗口与一条类型 7 描述符相交 | 只获得菜单前快照，尚未获取最终内存图 |

### MR3 可直接复用的数据

[拍屏转录](build-logs/sm8635/mr3/photo.txt) 与 [临时启动记录](build-logs/sm8635/mr3/fastboot-once.log) 对应。地址按左闭右开记录，末端地址不属于区间。

```text
MAP=127  STRIDE=48  HITS=1  FULL LIST
descriptor  [0x8c0000000, 0xb00000000)    9 GiB   type=7  RT=0
old window  [0x8c007c000, 0xac007c000)    8 GiB
offset      0x7c000 = 496 KiB
COVER=8388608 KiB   TYPE7=8388608 KiB   RT=0
```

FULL LIST 只说明相交条目完整，另外 126 条没有展示边界。旧窗口起点来自历史内核，不能直接固定到新内核。512 种对齐偏移在本次描述符范围内均可容纳 8 GiB，三组临时 ADT 回读成功。尚未证明固件能在正式加载阶段分配这些页。

[窗口外内存回放](build-logs/sm8635/mr2/window.md) 显示若启用外部表且容量足够，即使关闭引导服务回收，也可能列入上述 249.5 MiB。启用回收时还需复核 RAMOOPS 4 MiB。保留区不可只按类型 7 判为空闲。后续先复用 [MR2 数据](build-logs/sm8635/mr2/result.json) 和 [MR3 检查](ios27/check_mr3.py)，无需重复拍摄同一页面。

## 7. 三个独立阻塞

### 7.1 构建子系统选错配置

[board.toml](device-repos/UniXNU-chenfeng27/board.toml) 的 os_profile 已切到 `ios-27.0.1-24A446`，且 iPhone profile 已同步进 fork（`profiles/os/ios-27.0.1-24A446/`），CI 能直接选中 iPhone 身份。当前剩余阻塞在预链接回归策略：板级 `package/prelink-regression.json` 仍绑定 iPadOS 摘要 `38e6d9fa…`，与 iPhone 摘要 `fa07057b…` 不符，须用目标构建的 prelink 记录重生成（见 [derive_prelink_policy.py](ios27/derive_prelink_policy.py)）。

[scripts/gh-dispatch2.sh](scripts/gh-dispatch2.sh) 指向 SM8550 probe。[scripts/gh-dispatch-device.sh](scripts/gh-dispatch-device.sh) 虽可选择仓库，但不能单靠传入目标仓库名切换 OS。不要把历史触发命令当作 iPhone 构建命令。当前 Linux clang 对所需四参数 `__ptrauth` 支持不足，历史 arm64e 构建使用 macOS Apple clang。

### 7.2 加载器与内核版本未对齐

[加载器报告](build-logs/sm8635/ios-27.0.1-24A446/loader-header.md) 中旧 Darwin 23.6.0 样本可重现偏移。原厂 24A446 fileset 未通过现有加载器成员头检查。原厂缓存和最终移植内核属于不同输入，后者尚未取得。保留失败样本，取得目标产物后再检查实际成员布局、入口、大小和对齐。不要将参考 XNU 12377 记为原厂 XNU 13432。

### 7.3 正式设备树没有可交接的内存节点

[板级 DTS](device-repos/UniXNU-chenfeng27/dts/chenfeng27.dts) 生成的硬件 DTB 中启用的根级 memory 节点为零。fork 的 `scripts/unixnu/devicetree.py` 要求一个节点且只有一段 reg，当前错误为 `ADT handoff requires one contiguous DRAM range`。硬件 DTB 可编译，最终加载 ADT 仍未通过。核对加载器提供的 physBase、memSize、memSizeActual、topOfKernelData 与实际分配边界，单个容量字段无法描述离散空洞。

## 8. 建议接手顺序与验收条件

1. **先做离线配置选择测试。** 使用与 macOS 工作流相同的板仓库、defconfig 和目录布局，输出解析后的 OS 名、固件 URL、设备类、SoC 提交、内核路径和策略摘要。以独立配置保留 iPad 参考组。测试必须能识别同版本的错误固件、缺失的 profile 及不匹配的策略。先确认选对配置，再决定是否发起构建。
2. **核实源码与工具链。** 记录 XNU、SDK、Apple clang、六个依赖的实际版本及选择依据。当前源码差异未解决前，标为实验构建。对目标缓存独立复核预链接策略，保留原始分支约束和失败证据。不能用参考策略的通过记录代替目标验证。
3. **保留可复验的构建产物。** 经确认后再触发目标 CI。记录 run ID、三个仓库完整提交、解析配置、固件身份、原始日志、补丁清单、预链接报告。确认有权保存的实际内核文件及其 SHA-256 可在本地复核。若只拿到日志，明确标记产物缺失。
4. **用实际内核回放内存交接。** 先解析新内核布局，再核对实际分配请求、ADT 内存节点、保留区和帧缓冲区。增加边界不足、区间重叠、容量不一致的拒绝测试。把菜单前证据与最终交接证据分别记录。
5. **分阶段验证平台功能。** 当前只有 CPU0 和基础中断、计时器描述。UFS、SMMU、显示、GPU/GMU、其余 CPU 和根文件系统均需独立验证。板配置的 userdata 起止 LBA 仍为零，占位值不得用于分区操作。内核构建成功不会自动产生可启动系统。

## 9. 容易重复踩到的构建问题

- 板级 components.include 会替换架构列表，当前保留 ArmDTPlatform、ArmCpu、XnuPrelink 三项。删掉 XnuPrelink 会使组装目录缺少对应工具。
- EXTRA_LD_ARCHIVES 只作用于主链接，参考链接的符号解析要单独检查。历史 sleep hook 处理仅用于参考构建，实际平台电源管理仍待实现。
- 架构配置可能覆盖 defconfig，以最终解析结果为准。TOML 的 patch_series 应放在正确表内，避免意外归入 kernel.prelink。
- 区分板仓库 scripts 与 package 的挂载位置。工作流取到的文件路径应以运行日志和组装目录为准。
- runner 曾遇到 liblzma 测试和 Xcode 版本读取问题。历史处理见 [CI 附录](AI-HANDOFF-CI-history.md) 第 5 节。若 runner 变更，重新判断适用性。

## 10. 授权和操作边界

此前 MR1、MR2、MR3 的单次临时启动均已使用。历史授权不延续到下一次重启。用户曾确认手机已有 Root，历史安卓采样只读。当前任务是交接整理，不含设备操作或对外上传。

若确需新的真机实验，先说明新增信息、镜像摘要、预计中断时间、恢复方式及是否需要拍照，再取得该次授权。历史内存诊断未刷写分区、未切槽。不要把旧照片中的提示当作执行指令。交接时不需要分享 API 密钥、令牌、完整设备序列号或账户配置。

## 11. 可直接发给下一个会话

> 请在 E:\新建文件夹 (2) 继续 chenfeng27。先读 HANDOFF-P09B.md 及 HANDOFF-P09B-CHECKS.md，保留各仓未提交和未跟踪文件。按主文档第 6 节先做 P0-9B.1 离线验证，使用现有成品回读和 60801 的内存布局代码，保留旧 8 GiB 越界反例。区分历史真机、当前主机测试和临时对照。不要查询或操作手机，不运行恢复脚本，不改原件，不上传或触发远程构建。
