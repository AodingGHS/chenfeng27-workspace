# Chenfeng 安卓运行时内存核对

系统 OS3.0.310.0.WNJCNXM，槽位 _a，SoC 编号 614，ADB UID 2000。采样见 [adb.txt](adb.txt)，逐节点数据见 [android.json](android.json)。

运行时目录与原厂合并设备树的 60 个保留区节点名称一致。47 段固定区和 11 个动态池的 no-map、reusable 标记一致。两处 demura 可见 reg 属性，值不可读。

MemTotal 为 11,542,188 KiB，CmaTotal 为 548 MiB。两者均经 zoneinfo 页数核对。原厂可复用区包括固定 176 MiB、动态 372 MiB。总量一致。总量无法验证单个区间的地址或归属。

## Mu 静态表以外的固定区间

容量来自原厂设备树，标记由安卓节点目录复核。

| 节点 | 属性 | MiB |
|---|---|---:|
| hyp_mem_database_region@825a0000 | no-map | 0.375 |
| global_sync_region@82600000 | no-map | 1 |
| qdss_apps_region@82800000 | reusable | 32 |
| xbl_ramdump_region@84a00000 | no-map | 2 |
| dsm_partition_1_region@86b00000 | no-map | 55 |
| wlan_msa_region@a6400000 | no-map | 12 |
| trust_ui_vm_region@f3800000 | reusable | 68 |
| oem_vm_region@f7c00000 | reusable | 76 |
| llcc_lpi_region@ff800000 | no-map | 3.5 |

## 地址范围的条件推算

Normal 区跨度 [0x816e1000, 0xb00000000)，其中可能有空洞。普通 ADB 不能读取 block_size_bytes。
假设首尾可见块分别包含该区首尾页，且块大小为二的幂，则每块为 128 MiB。按此估计，4 GiB 以下缺少以下块编号。
- memory18 对应 [0x90000000, 0x98000000)，完全落在原厂 no-map 区域内。
- memory27 对应 [0xd8000000, 0xe0000000)，完全落在原厂 no-map 区域内。

[Linux 内核文档](https://docs.kernel.org/admin-guide/mm/memory-hotplug.html) 说明单个可见内存块内部也可能存在空洞。不能把块编号换算结果当作可分配地址。

## 验证边界

没有读到运行时 reg 值、/proc/iomem、原始 FDT 或 EFI 内存图。安卓采样不能替代 Mu 的 EFI 描述符。上次 MR1 停在 no boot entry found 菜单，未取得 MR1 表格。
