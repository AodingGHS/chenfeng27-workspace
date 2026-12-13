# 小米 Civi 4 Pro · iOS 27.0.1 开机路线

**当前目标为 iPhone 版 27.0.1（24A446），arm64e。** [迁移配置](ios27/target.toml) 用于选择目标固件，尚非可直接构建的 UniXNU 板级配置。以下新目标优先于旧版记录。

1. [x] 核对 [Apple 固件清单](ios27/BuildManifest.plist) 内 iPhone17,1 / d93ap 身份。使用 [完整系统组件路径](ios27/selected.json)，排除 Recovery 身份。固件条目名只用于选取组件，不触发擦除。
2. [x] 临时引导 [CPU 检查镜像](out/Mu-chenfeng-ios27-cpu.img)，已拍下 IOS27 CPU CHECK 页面。启动核 EL1 报告 APA3=5、GPA3=1。
   - [ ] 验证全部启用 CPU 及 EL1、EL0 实际兼容性。参考 [UniXNU arm64e 要求](https://unixnu.com/porting/arm64e)。
3. [x] 完成 [iPhone 固件输入配置](ios27/iphone-inputs.toml) 和 [组件名对照](ios27/fileset-report.json)。详见 STATUS §156。
   - [x] 验证 [依赖解析及 defconfig](ios27/config-check/result.json)，完成 [5 个 XNU 汇编文件的试编译](ios27/config-check/xnu-smoke.log)。
   - [x] 启动参数布局对照、CFUM 主机测试及 [UFS 诊断对象编译](ios27/config-check/ufs-compile.log) 通过，限制见 STATUS §158。
   - [x] 接入 [SM8635 本地硬件描述](device-repos/UniXNU-sm8635-common/README.md)，完成单核配置与原厂 FDT 的离线核对。
   - [x] 验证 [iPhone 与 SM8635 联合配置](ios27/check_iphone.py)，完成原厂 DTBO 和 Mu DDR 静态比对。运行时内存、ABI 与驱动仍需单独验证。
   - [ ] 补齐 SM8635 平台源、驱动归档和构建规则。以本地 ipados-27.0.1-24A446 作架构参考，建立 iPhone 专用系统配置、内核与驱动构建、设备树、信任缓存和验证策略。不可复用 iPad 内核哈希或根镜像。核实最新 [上游镜像要求](https://unixnu.com/guide/requirements)。
4. [ ] 在 27 版内核复现 CFUM，继续 UFS 内存归属、DMA、NOP 与稳定只读测试。基线两次诊断均 matched，未提交 UFS 命令。
5. [ ] 在 27 版验证 GPT、系统镜像完整性、APFS、launchd 和图形界面。以两次独立冷启动进入可辨识的设置、锁屏或桌面为验收，保留启动与稳定性证据。任何新的分区写入或清除数据须另获授权。

## 以下为 17.7.11 硬件基线历史记录

> **2026-12-13 M1b 更新**　旧 DMA 偏移未经证明，推算的固件页与历史内核范围重叠。暂停旧版提交实验。当前 [M1b](out/vendor_boot-chenfeng-m1b-check.img) 只用于映射前诊断，尚未上机。详见 [STATUS §148](STATUS.md) 和 [哈希记录](build-logs/chenfeng-m1b/build.log)。

## 原始基线

2026-12-13 · chenfeng / SM8635 · UniXNU 0ae5817 · iPad7,1 / j120ap / 17.7.11 (21H461)

**当前在 M1，诊断镜像已完成离线验证。** 上次真机已进入 XNU 和 NativeUfs，未证明一次有效 NOP 响应。v2 仅作离线基线，暂不推荐直接刷机。已恢复安卓的记录见 [STATUS §144–145](STATUS.md)。本次未操作手机。

### M1 最新结果（2026-12-13）

- [独立源码](chenfeng-m1/NativeUfs/NativeUfs.cpp) 在最早的 UFS 命令前解析等待参数。模式 3 的完成等待不依赖 IRQ、WFE 或 IODelay，唤醒与 LUN 重试等待增加次数上限。单次 MMIO 或读时钟不返回仍可能卡死。
- [队列检查](chenfeng-m1/NativeUfs/RootQueue.h) 复核当前列表、运行位、未完成请求和错误位。[槽位检查](chenfeng-m1/NativeUfs/RootCommands.h) 在 UCD 清零和提交前核对单槽索引、指针和总线地址。尚未证明固件页已保留，也未证明旧 data abort 已解决。
- [检查脚本](scripts/check-chenfeng-m1.sh) 通过 ARM64 对象编译和[九组主机测试](build-logs/chenfeng-m1/check.log)。独立编译对 XNU 头文件的 12 条初始化警告保留提示，未作为错误处理。见[新增测试](build-logs/chenfeng-m1/ChenfengM1.log)。
- [构建脚本](scripts/build-chenfeng-m1-check.sh) 使用独立驱动与板级副本。两轮内核编译完成。首次打包后校验器误读头字段退出，修正后用[独立校验器](scripts/verify-chenfeng-m1.py) 验证同一产物并回读，见[结果](build-logs/chenfeng-m1/verification.log)。旧 WSL 源码和板级配置保留，WSL 默认的 chenfeng 构建输出已更新为诊断版。
- [M1 check](out/vendor_boot-chenfeng-m1-check.img) 编译时附加诊断参数缺失即停的保护。预期显示 `M1 check: idle wait=3` 及 live、expected、dma、bytes、bias。这是有意的 panic 截止点，发生在映射固件列表和提交 NOP 前。若地址不同或队列忙，保存整屏信息，不沿用旧地址。即使结果为 idle，也要核实固件内存归属后才能进入下一阶段。
- [完整窗口复核](scripts/verify-chenfeng-windows.ps1) 逐字节读取本机 OS 和 SystemOS，两个实际 SHA-256 都与清单匹配，见[日志](build-logs/chenfeng-m1/windows.log)。这补充了下文早期首块测试，不代表已验证出处签名或手机内容。

首次开机以真机出现可辨识的设置界面、锁屏或桌面为准。建议再做两次独立冷启动，每次记录进入界面的时间、画面更新或输入响应，观察 5 分钟无崩溃、重启或静帧假象。注明是否依赖电脑临时引导。触控、无线通信、日用稳定性和脱机自启分别跟踪。

## 代码检查和优先级

下列驱动文件相对 WSL 的 `~/chenfeng-local/drivers/NativeUfs`。板级配置在 `~/UniXNU-chenfeng/board.toml`。行号对应[检查时的源码哈希](build-logs/boot-audit-20261213/check.log)。

| 优先级 | 证据与影响 | 下一项可验证的改动 |
|---|---|---|
| P0 | NativeUfs.cpp:1306–1319 直接采用大于 1 的地址。RootQueue.h:21、63 的 adopt 分支跳过接管前检查，只在启动时看运行位。历史 UTRLBA 无法保证本次地址或页归属。 | 在写描述符前核对当前地址、对齐、范围、映射属性、固件页保留和空闲状态。地址不符、无法读取或有在途命令时停止并报告，不试写。 |
| P0 | CompletionWait.h:15–24 定义模式 3，NativeUfs.cpp:1144 只接收到 2，且解析依赖进入 hostEnableInterrupt。现有 CompletionWait 测试未覆盖参数入口。 | 在首条命令前独立解析，测试缺省、0–3、非法值和无 IRQ 情形。记录实际模式。无中断也可能落到 Pause，不能据此断言旧卡死由这个问题导致。 |
| P0 | TransferPoll.h 的次数上限要求每轮能返回。NativeUfs.cpp:1057–1068、2240、2252 仍有 IODelay 和 IOSleep。 | 分开记录一次轮询、设备唤醒、LUN 重试的前后进度。测试时钟停滞、命令超时和错误退出。卡在单次调用时不得将 pollcap 当作保护。 |
| P0 | RootCommands.h:30–40 已初始化 UCD 和数据指针，NativeUfs.cpp:1336–1340 只是重复赋值。旧崩溃原因仍待证实。 | 比较初始化后和 hostIssue 入口的槽号、指针、范围及缓冲区生命周期。异常时保留 PC、FAR、寄存器与对应构建号。 |
| P1 | RootTransportLayout.h:31 使用条目 2s，adopt 按 32s 字节定位。NativeUfs.cpp:1190、1965 的多槽升级还可能换掉列表。 | v2 的 dma=1 只分配单槽，当前不触发。先保持单槽，扩展前测试描述符地址、门铃位和反向索引一致，确保不改写固件列表归属。 |
| P1 | board.toml 默认仍含 probe=10、trace=5，first_lba=0。adopt-arg-build.sh 临时替换启动参数，部分失败只打印返回码。 | 固定独立配置，构建失败立即停止，异常退出还原配置。以成品参数和哈希验收。真实 GPT 数据只从本机只读结果填入。 |
| P1 | 构建树 scripts/build-native-ufs.sh 使用不执行真实签名验证的 VerifiedRoot 桩。board.toml 把 SystemOS 标成可选，NativeUfs.cpp:3780 附近要求两个不同窗口。 | 恢复真实验证实现和匹配的镜像材料，正例通过、篡改样本被拒绝。两个窗口都到位才验收发布。 |

## 分阶段验收

### M0　基线和恢复准备

- [x] 记录 [v2 构建日志](build-logs/adopt-arg-build.log)、[实际启动参数](build-logs/run/adarg_adoptaddr-v2.log)、恢复文件哈希和主机测试。
- [ ] 连接后只读核对设备代号、启动模式、当前槽、安卓启动状态及备份情况。确认能回到引导菜单。
- [ ] 将恢复原厂引导和清除数据分开。现有恢复脚本默认会擦除 metadata 并格式化 userdata，不能当作无损回退。任何写分区或清数据操作前单独确认范围。

### M1　单槽 UFS 通信

- [x] 增加地址、等待、指针检查及主机回归用例，构建独立诊断版。保留 v2 作为对照。
- [ ] 真机核对 M1 诊断页。检查实际 UEFI 内存映射和页归属，确认队列页面不会被重用。
- [ ] 真机确认队列状态和有效模式，记录 NOP OUT 对应 NOP IN、OCS=0 和响应头。门铃写入返回或彩条消失不足以验收。
- [ ] 电源模式查询成功，按需唤醒，LUN 0 就绪。重读相同只读块并核对一致性。若失败，按 NOP、query、wake、LUN 四段查最后成功点。

### M2　真机分区和根镜像

- [ ] GPT 头和分区表 CRC 通过，取得唯一 userdata 的起止 LBA、逻辑块大小和容量。对比实际首块和本机 SHNGROOT 清单。
- [ ] 上次恢复格式化了 userdata。若返回 manifest status=1，先核实首块类型，保留安卓数据。若是 GPT header read 失败，继续查块读取。两者不能混为同一种故障。
- [ ] 确定隔离测试介质或备份恢复方案。如必须覆盖 userdata，说明将丢失的内容并取得明确授权。核验真机 manifestStatus=0、OS 与 SystemOS 的名称、范围、摘要及抽样读取。

### M3　发布根设备和 APFS 挂载

- [ ] 核对真实 VerifiedRoot、镜像版本及校验材料。保留验证失败原因，调试桩的结果不计入完整性验收。
- [ ] 记录两个窗口配置和 IOMedia 发布结果、根设备选择、APFS 探测与 mountroot 返回值。若等待根设备，先区分未发布、匹配失败或文件系统拒绝。
- [ ] 确认系统卷可读、数据卷或临时可写层可用，并记录首次访问用户空间程序的结果。

### M4　用户空间

- [ ] 证实 PID 1 为 launchd 并持续运行。核对 dyld 共享缓存、信任材料、系统服务和数据目录。保留首个失败服务及退出原因。
- [ ] 验证时钟推进、调度、定时唤醒和持续读盘。区分单服务重启、内核 panic 与整机复位。

### M5　图形开机和复现

- [ ] 区分内核 GOP 日志与用户空间显示。依次确认显示服务、图形合成、SpringBoard 或设置流程、首帧与连续刷新。黑屏时先确认用户空间是否存活。
- [ ] 存档首次可辨识系统界面，再按文首标准复测。每轮记录设备、槽位、UEFI/内核/镜像哈希、参数、最后成功阶段、时间、照片或日志、回退结果。
- [ ] 可重复后再评估脱机引导、触控、存储持久化、多核、GPU 加速、充电与温控。若某项直接阻断开机，提前到对应阶段。

## 可复核的离线结果

在项目根目录运行 `wsl.exe -e bash scripts/check-chenfeng-boot-host.sh`。依赖 WSL 的 GCC/G++、OpenSSL 开发库、ASan/UBSan、现有源码和 C 盘镜像。见[脚本](scripts/check-chenfeng-boot-host.sh)及[结果](build-logs/boot-audit-20261213/check.log)。

8 组通过。TransferPoll、CompletionWait、RootLayout、RootDiagnostics、RootPublication 直接跑现有用例。RootWindowRead 在测试副本中统一无符号整数类型，RootCommands 通过编译参数补足测试桥缺失的返回码。VerifiedTableCache 链接独立的真实验证库，不能推断 v2 也链接了它。原 Clang 测试入口因缺 ASan 运行库未通过链接。

本机 userdata.img 共 9,382,658,048 字节。实际读取首块 4096 字节，SHNGROOT v1 清单摘要正确，OS 和 SystemOS 两个窗口通过[模拟 GPT 测试](build-logs/boot-audit-20261213/RootLayout.log)。未做整盘内容校验。主机用例不覆盖真实控制器、固件队列、XNU 调度或实际挂载。

| 文件 | 本次实测 SHA-256 |
|---|---|
| out/vendor_boot-chenfeng-ipad-adoptaddr-v2.img | `7985fc310089e7a37054a17050331200affc5eb2259ba876dc9c068b110c13cd` |
| C:\cf\uefi.img | `26b8576f2a2138dc2b8d733c50e46bb02c94558372980fbf6500a26d4655a352` |
| C:\cf\restore\vendor_boot-stock.img | `0bf4a80a28ee09168bcc5b99d56c07d0372dd6e2a1167b55f88a4950acecfdab` |
| C:\cf\restore\misc-fixed.img | `ff2d688bf1f88b2a968b043a12a73d347ca422a2e6aeff90de3c57046ed26f82` |
