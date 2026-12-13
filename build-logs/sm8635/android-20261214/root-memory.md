# 小米 Civi 4 Pro 安卓内存实测

设备 chenfeng，SoC 614，系统 OS3.0.310.0.WNJCNXM，槽位 _a。采于同一次安卓启动。所有结束地址均不计入区间。

原厂 47 段固定区间的起点和长度均与运行时设备树、安卓启动日志一致。11 个动态池的落点见下表，大小、对齐和允许范围通过校验。以上区间彼此不重叠。

内存块大小为 128 MiB。13 个 CMA 池合计 548 MiB，逐个起点与大小均匹配启动日志。两个 demura 节点的 reg 均为零，日志显示预留失败。

## Mu 静态表外的固定范围

| 节点 | 起点 | 终点 | MiB | 属性 | System RAM 交集 MiB | reserved 交集 MiB |
|---|---|---|---:|---|---:|---:|
| hyp_mem_database_region | 0x825a0000 | 0x82600000 | 0.375 | no-map | 0 | 0 |
| global_sync_region | 0x82600000 | 0x82700000 | 1 | no-map | 0 | 0 |
| qdss_apps_region | 0x82800000 | 0x84800000 | 32 | reusable | 32 | 32 |
| xbl_ramdump_region | 0x84a00000 | 0x84c00000 | 2 | no-map | 0 | 0 |
| dsm_partition_1_region | 0x86b00000 | 0x8a200000 | 55 | no-map | 0 | 0 |
| wlan_msa_region | 0xa6400000 | 0xa7000000 | 12 | no-map | 0 | 0 |
| trust_ui_vm_region | 0xf3800000 | 0xf7c00000 | 68 | reusable | 68 | 68 |
| oem_vm_region | 0xf7c00000 | 0xfc800000 | 76 | reusable | 76 | 76 |
| llcc_lpi_region | 0xff800000 | 0xffb80000 | 3.5 | no-map | 0 | 0 |

System RAM 为父级范围，reserved 可为其子范围。两列不相加。no-map 区域可以不出现在该资源表中，内核启动日志仍记录其预留。

## 安卓动态池及与 Mu 静态表的交集

| 池 | 起点 | 终点 | KiB | Mu 表项及重合量 |
|---|---|---|---:|---|
| mem_dump_region | 0xafe800000 | 0xb00000000 | 24576 | 无 |
| cdsp_eva_region | 0xfc800000 | 0xfcc00000 | 4096 | 无 |
| linux,cma | 0xd2c00000 | 0xd4c00000 | 32768 | Display_Demura 18 MiB |
| adsp_heap_region | 0xd2000000 | 0xd2c00000 | 12288 | 无 |
| secure_cdsp_region | 0xe6c00000 | 0xe9400000 | 40960 | 无 |
| qseecom_region | 0xfe000000 | 0xff800000 | 24576 | 无 |
| qseecom_ta_region | 0xd4c00000 | 0xd8000000 | 53248 | Display_Demura 25 MiB |
| debug_kinfo_region | 0xafe7ff000 | 0xafe800000 | 4 | 无 |
| non_secure_display_region | 0xe9400000 | 0xf3800000 | 167936 | 无 |
| va_md_mem_region | 0xfd000000 | 0xfe000000 | 16384 | 无 |
| vm_comm_mem_region | 0xfcc00000 | 0xfd000000 | 4096 | 无 |

## 容量核对

按 4096 字节页向内对齐运行时内存区间，合计 2,958,237 页，与 zoneinfo 的 present 一致。资源表的 System RAM 少 4,096 字节，恰好对应独立标为 reserved 的 debug_kinfo_region。

## 适用范围

旧版 XNU 声明窗口 [0x8c007c000, 0xac007c000) 与安卓 System RAM 相交 8192 MiB，与本次启动日志中的 58 段预留区有 0 处相交。这个历史窗口只用于比较。

安卓与 Mu 属于不同的启动环境。静态地址重合不能证明同时占用，安卓内存图也不能证明某段在 Mu 中可分配。本次没有获得 Mu EFI 描述符。

[只读采样](root-adb.txt) · [逐段数据](root-memory.json) · [原厂与 Mu 对照](../memory.md)
