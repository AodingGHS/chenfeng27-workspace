# Chenfeng 加载器内存分配复核

2026-12-14。只在 WSL 主机运行，未修改加载器和手机。输入为 [MR2 转录](photo.txt) 中 01–12、14 行，每个整段同类型的范围模拟一个 48 字节描述符，HYP 留空。省略 13 和 15–17，其他未观测地址留空。真实描述符的起点、分段和最终类型未知。

## 代码路径

[DarwinBoot.c](../../../chenfeng-handoff/DarwinBootPkg/Driver/DarwinBoot.c) 与 [MemoryWindow.h](../../../chenfeng-handoff/DarwinBootPkg/Driver/MemoryWindow.h) 的本地副本。

- 1151–1204 行。缺少 darwinboot-memory-excluded 时整窗申请连续常规内存。提供该表时先按高地址可用段计算跨度，尝试只申请连续头部，失败可退回配置大小。DarwinWindowStart 按窗口可用量排序，同分取低地址。高地址计算决定大小，不限定起点。
- 656–674、1206–1235 行。内核后按 16 KiB 对齐放启动参数，后移 4 KiB 放设备树，随后是按页对齐的内存盘、信任缓存和按 16 KiB 对齐的附加数据、策略。分段模式的头部还留出 max(32 MiB, 窗口大小 / 64)，8 GiB 时为 128 MiB。缺实际产物，不能给出 27.0.1 的确切头部长度。
- 1276–1290、1392–1434 行。仅当存在 darwinboot-memory-outside 时计算窗口外表。outside-bs=0 仍会接纳常规内存。CollectUnreleasedInputs 只处理加载器输入。最终循环重新取得内存图，记录快照后处理输入与回收，再生成外部表和窗口内排除表。DescribeWindow 检查连续头部，扣除窗口内排除量。需要同时核对两张表。

## 受控回放

命令为 `wsl.exe -e bash ios27/check_mr2_window.sh`。[脚本](../../../ios27/check_mr2_window.sh) 先调用 MR2 核对逻辑，再用 [主机测试](../../../ios27/test_mr2_window.cpp) 直接调用原版头文件。G++、UBSan 与断言通过。下表假设主窗口固定为历史 8 GiB，未模拟其他加载器输入或额外回收。显式排除是测试传参，未应用到固件。

| 含引导服务内存 | 槽数 | 模拟排除 | 返回条数 | 窗口外合计 MiB |
|---|---:|---|---:|---:|
| 否 | 32 | 无 | 7 | 249.5 |
| 否 | 1 | 无 | 1 | 144 |
| 是 | 32 | 无 | 7 | 253.5 |
| 否 | 32 | 01–09 | 0 | 0 |
| 是 | 32 | 01–09 | 1 | 4 |
| 是 | 32 | 01–09 和 RAMOOPS | 0 | 0 |

TRUSTUI 与 OEM 相邻，合成一个 144 MiB 区间。引导服务数据额外纳入 RAMOOPS 4 MiB。单独将 LLCC 后方扩展 2 MiB 作为合成对照，排除后只留下从 0xffb80000 开始的 2 MiB。结果只适用于上述样本，无法推算完整图中的实际排序。

历史窗口本身排除量为零。假设其起点正好是描述符起点，采用历史偏移 0x7c000 和模拟头部 256 MiB，自动跨度向外对齐后为 8194 MiB。另以固定 8192 MiB 选址，候选起点后移 2 MiB，末尾 2 MiB 落在未描述区域并被排除。两项均为边界演示，不能据此确定真机起点。

## 适用条件

[历史板级配置](../../chenfeng-handoff/m1-board.toml) 只见 owned_memory_size。WSL 的 UniXNU 0ae5817 中 scripts/unixnu/devicetree.py 第 339–354 行仅在 owned_memory_outside_ranges 启用时生成外部表，可另写 darwinboot-memory-outside-kept。该仓库 git grep 仅在 macOS 27.3 的 window-outside-memory-adoption.patch 中找到相应消费代码，无法据此确认目标 iOS 内核支持。

在拿到目标 ADT 与内核前，建议保持窗口外内存扩展关闭。后续先核对实际属性、内核读取路径，再检查最终主窗口、头部和外部表与原厂保留区的交集，不能只依赖 outside-bs 开关。没有证据显示真机 XNU 已经使用这些地址。
