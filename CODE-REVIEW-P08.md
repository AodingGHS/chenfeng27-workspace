# Chenfeng 代码审查与 P0-9 验证计划

2026-12-14 · 主仓库 b92690b · 诊断补丁 60801 · 实机记录 P0-7 + P0-8

## 结论和证据

最先处理恢复脚本的数据风险，其次修正成对交付的 ADT 和 TrustCache。保留内核、原始压缩镜像、vendor_boot、所有校验及现有反例。此次仅在主机做回放和临时生成，没有连接手机、重打固件或推送二进制。

[真机记录](build-logs/p0-8/DEVICE-RESULT.md) 及照片 1797212700532.jpg 记录到回车 U=000D、07 CALL LOADER、08 至 13、Compromised Data 和 firmware retained。这个启动尝试已进入加载器，未看到 14 VIDEO / MEMORY 或 XNU 接管。P0-7 已从 RAM 卷读出 469 字节 TOML 并应用成功。Self 缺 SFS 与 RAM 卷加载成功可同时成立。没有证据把本次失败归因于按键、文件被篡改或历史 diag3–5 不出页。

### 已验证的上游方案

- [UniXNU 的 payload 约定](https://github.com/UniXNU/UniXNU/blob/main/docs/concepts/payload.md) 和 [DarwinBoot 源码](https://github.com/UniXNU/DarwinBoot/blob/main/DarwinBootPkg/Driver/DarwinBoot.c) 可供对照。判定以本机 60801 的实际函数为准。
- [bundle-ipsw-trust.py](https://github.com/UniXNU/UniXNU/blob/main/scripts/bundle-ipsw-trust.py) 有现成实现。本机使用的脚本与 UniXNU 固定版本 0ae5817064e64896e2bdb1b73ec5bbce6d7d68ff 中的脚本 SHA-256 一致。输入是本地 24A446/d93ap/StaticTrustCache。原件 91,753 B，IM4P/trst。生成 91,736 B、1 个 v2 模块、3,821 条记录，SHA-256 为 d716524c9b09ac7f90aeef97b48f36509c51b3c58ef27d289b90475e12b932d7。此次样本的输出从第 8 字节偏移起与原件从偏移 25 起完全相同。不要把这两个偏移硬编码为通用解析规则。
- 仓库 Python 检查通过，从 60801 提取的 ValidTrustCaches 函数在主机上也接受新文件，拒绝旧文件。主机适配了 U32 和 CompareMem。结论限于结构可接受，仍需核对内核与输入的构建来源。
- 对照 [UniXNU 设备树生成器](https://github.com/UniXNU/UniXNU/blob/main/scripts/unixnu/devicetree.py)，本机用 UniXNU-fork、chenfeng27 配置与 out/firstboot/hardware.dtb 分别生成。默认 10,552 B，启用 trust 后 10,604 B。递归解析到文件尾，和 out/firstboot/kernel.macho.adt 对照，前者差异为 /chosen/random-seed，后者另增 /chosen/memory-map/TrustCache 的 16 字节全零属性。随机种子应保留随机性，逐属性比较时单独标注。
- 这些是可复用的组件。尚未完成新文件的整包回读、真机第 14 阶段或 XNU 启动验证。没有确认可直接替代本项目的整机镜像。

## 问题清单

位置以当前工作区为准。DarwinBoot.c 指 chenfeng-handoff/DarwinBootPkg/Driver/DarwinBoot.c，补丁行号指 diagnostics/p08/60801.patch。历史脚本风险与当前实机路径分开列出。

### 立即处理

1. **恢复脚本默认清数据。** scripts/restore-android.ps1 第 54–70 行会写 vendor_boot_a、vendor_boot_b 和 misc，默认还清 metadata 和用户数据。KeepUserdata 仍会写双槽和 misc。C:\cf\restore\restore-android.ps1 与仓库文件 SHA-256 同为 2c5860ba02afce70f5b58e0f52730c07632cca4f8498cb999eb2aeb1ad3ba80b。暂停使用。独立实现默认只预览、只恢复确认过的改动分区的工具，清数据不能作为默认行为。
2. **设备脚本可能误报成功。** scripts/run-image.ps1 和上述恢复脚本截取外部命令尾行，关键写入后未逐次判定退出码。前者写失败后仍可 boot，NoBoot 可返回 0，后者超时后仍到 done。要求每步失败即停，保存完整输出和退出码，区分设备出现、系统启动完成和超时。
3. **目标和版本缺少绑定。** run-image.ps1 默认旧 vb-utrlrsr.img，检测到 Android 还会自动重启。设备列表匹配不能确认唯一目标、机型、当前槽和固件配套。改为显式选择设备和输入，预检摘要、槽位和恢复文件。模拟多设备、错误机型、失败和超时。
4. **旧 ADT 缺占位。** scripts/adt-generate.sh 第 26 行默认生成，原 P0-7 的 /chosen/memory-map 实测只有 name。DarwinBoot.c 第 391–394、1099–1109 行在读入文件后会先检查偏移。缺项即短路，单改文件仍会失败。
5. **信任缓存容器不匹配。** scripts/firstboot-package2.sh 第 17、46 行直接复制 StaticTrustCache。DarwinBoot.c 第 430–456 行按集合解析时读得计数 1,711,375,152，超过 128。单加占位仍不够。使用上述上游工具并保留校验。

### 启动诊断及可靠性

6. **拒绝启动后有意停机。** DarwinBoot.c 第 1455–1471 行 Fail 清理并打印后调用 CpuDeadLoop，后面的返回不可达，解释了错误出现后菜单不再响应。把诊断停留做成明确策略，仅在确认尚未退出引导服务且清理完成的路径允许返回。退出引导服务后不能沿用菜单返回逻辑。
7. **第 13 阶段过宽。** 60801 中 13 到 14 之间还包含 .gpuaddon 和 .vroot 等检查。增加读文件返回码、大小、占位检查、格式检查及各附加文件的独立标记，失败保留首个错误。照片不足以证明具体命中哪一行。
8. **早期诊断读边界。** chenfeng-mu/Platforms/Xiaomi/chenfengPkg/Diag/ChenfengDiagDxe.c 第 115–145 行取 64 位 HOB 前未判长度，未先确认 End 大于 Start 且可读就读 16 字节，bootargs 按无界终止串输出。先判长度和可读范围、限制输出。该驱动还固定停留 20 秒，应与菜单等待分开计时。
9. **诊断协议兼容。** 补丁第 1352–1356 行定位指针后按消费者大小复制，未核验版本或有效长度。旧 376 B 与 400 B 布局混用会有错位或越界风险。没有发现本次同构建错配。定义新版本时加入长度和版本检查，不兼容则显示 NO TRACE。
10. **按键错误和无键混用。** 补丁第 1656、1686–1687 行将任意 EFI_ERROR 当无键，设备错误也可解除 blocked。仅 EFI_NOT_READY 确认空队列，其他错误单列计数，保留超时退出。
11. **计时与页脚。** 补丁第 1780–1870 行累计每次 Stall 的名义 250 ms，绘制和协议耗时未计入。强制窗口仍提示任意键。改用单调时钟和阶段提示，加入慢绘制模拟。现有主机测试不能证明真机恰好 120 秒。
12. **配置遥测冲突。** 补丁第 810–829 行将 TomlLine 置零，ApplyRoot 后诊断写 OK 和 0，另一处却从 Config->Error 判 Invalid。统一状态来源，未知行号明确显示未知。测试 TOML 合法但配置内容无效的情况。
13. **卷溢出丢记录。** V+ 只保留第六个之后最后一次尝试，无法追溯中间卷。保留首个关键失败及卷编号。count=7、SCAN 1 对应枚举七卷后首卷成功，不能解释成扫描了七次。

### NativeUfs 独立风险

14. **高优先级，SMMU 所有权判断不一致。** chenfeng-m1/NativeUfs/SmmuTakeover.h 第 53–81 行，ourBank 与 ownBank 判断映射类型用的字段不一致，后者使用了 bank 编号低位。tests/SmmuTakeover.cpp 第 25 行预期拒绝但实际接受，普通和带检测的构建都复现。该路径不得据此放行实机存储接管。先统一字段解码，无法证明独占时拒绝，保留原有反例。
15. **冲突扫描与顺序有关。** 同段循环中途更换候选 bank，之前的记录不会按新 bank 重查，ownBank 又跳过部分状态检查。属于静态风险。应先收集再统一验证范围、占用及状态，打乱记录顺序做等价测试，拒绝时必须零写入。
16. **测试桥缺常量。** tests/RootCommandsBridge.cpp 第 11–13 行缺少 RootCommands.h 第 671 行所用 kIOReturnUnsupported，编译 ChenfengM1 和 RootCommands 均失败。同步测试桩并测试不支持的命令。
17. **跨平台类型推导。** tests/RootWindowRead.cpp 第 80 行 0ULL 与 UINT64_MAX 在本机类型不同，GCC 和 Clang 均拒绝。显式声明 uint64_t 元素类型。
18. **测试环境依赖。** check_root_path_host.py 默认查找 Homebrew，本机指定 /usr 后 Clang 21 仍缺 ASan 运行库。RootPathBridge 还依赖外部 verified_root.h。将依赖探测、缺失跳过和真实失败分开报告。以上结果不能解释 P8 13，尚无证据表明当时运行到 NativeUfs。

### 打包、复现和仓库维护

19. **ADT 新旧路径分离。** adt-generate.sh 写 out/firstboot，firstboot-package2.sh 读 build-logs/firstboot。改动生成器后可能仍打入旧文件。使用单次构建目录及完整输入清单。
20. **ADT 自检误判且错误被覆盖。** adt-generate.sh 第 34 行用 read_fdt 读取已序列化的 Apple 设备树。build-logs/adt-generate.log 中 Invalid FDT header 后仍出现 ADT_GENERATE_DONE。改用 ADT 解析器，失败返回非零。
21. **旧 FAT 生成方式仍会复发。** firstboot-package2.sh 第 49–54 行按文件大小加固定余量、每簇 8 扇区并丢弃 mkfs 警告。旧样本约 22,966 簇。保留 P0-7 的 96 MiB、每簇 2 扇区及实际簇数检查，对照 [EDK II FAT 驱动](https://github.com/tianocore/edk2/blob/master/FatPkg/EnhancedFatDxe/Init.c)。该问题在现有 P0-7 上已解决。
22. **旧转换工具语义不完整。** unwrap-trustcache.py 仅输出内部模块却称 bundle，类型、长度及截断检查不足。validate-trustcache.py 在最短长度检查之前读取 u32，极短输入会抛异常。统一使用上游打包器并增加短文件测试。
23. **旧版本输入易混用。** trust-bundle-durable.sh 固定 20H392，管道接 tail 且无 pipefail，错误后仍可输出完成。禁止将该输出用于 24A446，移入明确标注的历史流程。
24. **vendor_boot 校验脚本偏移错误。** verify-vendor-boot.py 将 16 当 ramdisk 大小、2096 当 DTB 大小、2108 当表项数。对照实际 vendor_boot.py 解析器，字段应分别在 24、2100、2116。命令行和其他字段也需统一解析。用原件和已知镜像做交叉验证。
25. **复现工具不验证新组合。** diagnostics/p08/pack.py 锁定旧 ramdisk2 和 P06C Mu 文件，检查四个文件数与 TOML 摘要前缀。它适合重放 P0-7，不能据此断言 60801 和新输入配套。新流程须绑定实际固件和每个文件的全摘要。vbmeta 字节保留、重打包一致均不能单独证明签名有效。
26. **反例回放不覆盖成功路径。** inspect13.py 固定读取 out 下旧镜像，断言缺占位和校验失败。即使先执行 pack.py，也不会自动检查新输出。另加显式输入路径及预期结果，旧反例独立保留。
27. **构建环境未完全固定。** check.sh 固定上游 package，复制当前 handoff，验证 18 个文件。Mu 依赖、工具链与外部仓库仍需预置。README 引用的 9e4097e4 本机属于 private-build 镜像，公开可获取性未确认。记录依赖版本和获取条件，不能把主机验证等同于固件复现。
28. **两个 Shell 脚本语法失败。** scripts/status-165.sh 第 81 行附近 Python 落在 heredoc 外，scripts/uefi-inventory.sh 第 18 行 gBS->HandleProtocol 未引用。修复后重新执行 bash -n。
29. **仓库噪声和发布风险。** 本次盘点 4,023 个跟踪文件中 2,425 个位于 build-logs，部分脚本依赖本机绝对路径，日志和历史测试副本易与当前代码混淆。建立允许提交的文件清单，保留必要的脱敏证据，发布前检查本地路径、设备标识和二进制。此项未认定已发生凭据泄露。

## 本轮验证范围

| 覆盖对象 | 实际结果 |
|---|---|
| 受 Git 跟踪的 1,420 个 sh、151 个 py、12 个 ps1 | Bash 语法失败 2 个，Python AST 和 PowerShell 解析未报错。没有批量执行设备脚本 |
| 60801 check.sh | 18 文件摘要通过，菜单 13、页面 26、格式化 15 及卷测试通过 |
| P0-7 inspect13.py | 镜像、压缩区、FAT 和四文件摘要通过，原始输入反例复现 |
| ios27 单元测试 | 34 项通过 |
| NativeUfs | GCC ASan/UBSan 下 RootLayout、RootDiagnostics、RootPublication、CompletionWait、TransferPoll 通过。其余失败或依赖缺失见上 |
| 覆盖限制 | 重点人工审查启动链、设备脚本和存储代码。未逐行审完全部历史副本、外部依赖及所有 C/C++ 分支，未做全量交叉编译、QEMU 或新一轮真机测试 |

## 建议执行顺序与放行条件

1. **先隔离危险脚本。** 恢复和部署先用模拟设备测试。任何预检失败或写入失败都须停止，默认不得清数据、写双槽或 misc。
2. **P0-9A 离线验证配对。** 从已确认匹配的输入生成独立候选文件。保留四组测试，旧 ADT 加旧文件、旧 ADT 加新文件、新 ADT 加旧文件均应拒绝，新 ADT 加新文件应通过这两项校验。此次分别验证了构件，尚未运行完整四组合加载器测试。
3. **P0-9B 验证交付。** 在现有不改原件的范围内先做临时文件系统回读和加载器主机测试，核对配置、内核、两项新文件和 FAT 几何。若需制作或写入新的 vendor_boot，先单独确认变更范围。不得沿用旧脚本直接刷机。
4. **P0-9C 真机验收。** 经授权后记录实际镜像摘要和分支状态。先以到达 14 VIDEO / MEMORY 为通过本阶段的标准，再观察 15 BEFORE MAP。若仍停在 13，按文件和返回码排查。进入 XNU 需要独立证据。
5. **并行修复存储测试。** 先解决第 14–18 项，补齐失败时零写入、不同顺序一致性和跨平台构建测试。测试通过前不推进 NativeUfs 实机接管。
