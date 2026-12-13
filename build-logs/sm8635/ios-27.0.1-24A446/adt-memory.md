# Chenfeng iOS 27.0.1 内存交接核对

**MR3 更新**　[实测边界与回放](../mr3/README.md) 已取代下文假设的描述符起点。按 MR3 观测到的 9 GiB 描述符，三组 8 GiB 临时 ADT 均回读成功。JSON 中 mr3_control 为更新结果，continuous_control 保留 MR2 假设对照。正式配置仍未通过。

2026-12-14。目标 iPhone17,1、d93ap、24A446，显式选择 iOS profile。默认板配置仍为 iPad。使用 UniXNU-fork fdac5e37 与 XNU ac9718fb。[结果与补丁哈希](adt-memory.json) · [离线脚本](../../../ios27/check_adt_memory.py) · [MR2 对照](../mr2/window.md)

## 当前阻塞

1. 重新编译的硬件 DTB 与 [旧 DTB](hardware.dtb) 逐字节相同。根节点下启用的 memory 节点为零。生成器 scripts/unixnu/devicetree.py 第 300–306 行要求一个节点且只有一段 reg，实测报错 `ADT handoff requires one contiguous DRAM range`。硬件 DTB 编译成功不能说明加载用 ADT 已生成。
2. [板配置](../../../device-repos/UniXNU-chenfeng27/board.toml) 带有 prelink-logged.py 和板级 regression_policy，超出 [iPhone 身份检查](../../../ios27/check_iphone.py) 允许的单个摘要字段。原始严格检查失败。诊断仅在确认这两项差异时，对临时投影复核其余身份和固件输入。ADT 和补丁分析使用原配置。没有批准预链接策略。当前 81 项补丁，旧报告为 80 项。
3. 对 XNU 的 osfmk、pexpert、bsd、iokit 及所选 81 个补丁全文检索，五个属性名均未命中。检查范围不含未取得的驱动和最终链接产物，无法排除间接读取。osfmk/arm64/arm_vm_init.c 第 1827、1842–1843、1941 行使用 physBase、memSize、memSizeActual、topOfKernelData。实际容量字段无法表达各个空洞的位置。

## 临时对照

在临时 DTB 中使用虚构的 256 MiB 单段，默认生成 dram-base 和 dram-size，五项自定义字段均缺省。显式设置测试选项后解析 /chosen，确认内存大小、窗口内排除表、窗口外表、额外保留表、加载输入记录分别为 8、32、48、16、64 字节。双段 reg 被拒绝。这些长度仅用于测试。未保存临时树，未将地址写入板配置。

[本地加载器](../../../chenfeng-handoff/DarwinBootPkg/Driver/DarwinBoot.c) 在缺少 darwinboot-memory-size 时使用 256 MiB 默认值。缺少 darwinboot-memory-excluded 时整窗申请，缺少 darwinboot-memory-outside 时不导出窗口外表。因此先前 249.5 MiB 为假设启用该表的回放结果。当前实际 ADT 在生成时已经失败。

## 下一步依据

### 连续内存临时设备树回放

[区间计算](../../../ios27/continuous_memory.py) 从安卓原始采样重算 System RAM 和 58 段预留范围，结合 MR2 第 14 行。历史窗口 [0x8c007c000, 0xac007c000) 覆盖 8192 MiB，在安卓 memory/reg 中分属两个相邻条目，分界为 0x980000000。整个窗口均在安卓 System RAM 内，未触及已知预留区。两次采样来自不同启动。

以下仅模拟连续分配路径。假设 EFI 描述符恰好从历史窗口左端开始，按加载器先向上对齐 2 MiB 再加内核偏移的公式计算起点。将剩余长度按 2 MiB 向下取整。枚举 512 种 4 KiB 对齐偏移得到 8188 或 8190 MiB。这是观察窗口内的几何上限，没有向固件申请内存。

| 偏移假设 | 临时起点 | 结束地址（不含） | MiB |
|---|---|---|---:|
| 零 | 0x8c0200000 | 0xac0000000 | 8190 |
| 历史偏移 0x7c000 | 0x8c027c000 | 0xac007c000 | 8190 |
| 最大页偏移 0x1ff000 | 0x8c03ff000 | 0xabffff000 | 8188 |

三组临时 DTB 均通过 ADT 生成和 /chosen 字段回读，确认 dram-base、dram-size 与 darwinboot-memory-size 一致，未生成排除表或外部表。将 payload.dram_size 增加 2 MiB 后，生成器均拒绝。输出见 [continuous_control](adt-memory.json)。临时树随测试结束删除。

[回归](../../../ios27/test_continuous_memory.py) 还验证了同样的 MR2 覆盖可以对应两个不同起点。若描述符实际始于 0x8c0000000，使用历史偏移时可从 0x8c007c000 开始。若始于 0x8c007c000，则候选起点向后移动 2 MiB。两种情况在 MR2 第 14 行均显示完整覆盖。加载器按实际描述符遍历，选中首个申请成功的候选，临时 ADT 中的 dram-base 不能保证申请地址。WSL 共 19 项测试通过。

### 仍待核实

先核实同一启动中 EFI 实际分配到的连续段、最终内存描述符与启动参数，再决定如何表达 DRAM。旧窗口 8 GiB 与合成 256 MiB 均不能作为实测配置。未确认内核读取排除表前，不应把跨空洞的地址范围当作整段可用内存。还需用真实目标构建单独校准预链接策略。

从工作区根目录运行 `wsl.exe -e python3 -B ios27/check_adt_memory.py`。成功退出表示复现了已知阻塞和对照行为，输出中的 strict_profile_passed 和 boot_ready 均为 false。
