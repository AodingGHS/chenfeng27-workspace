# 小米 Civi 4 Pro 内存保留区核对

暂按照片中的芯片号 614 选择原厂 FDT，合并 DTBO 索引 1。所有地址区间含起点、不含终点。完整数据见 [memory.json](memory.json)。

原厂 47 个固定区间去重后共 825.9473 MiB，其中 576.0723 MiB 与 Mu 静态 DDR 条目相交。9 段完全在表外，0 段仅部分在表外。表外范围合计 **249.875 MiB**。固定区间内部有 0 对重叠，Mu 表内部有 0 对重叠。

## 需要核对的固定保留区

| 原厂节点 | 表外起点 | 终点 | MiB | 属性 | 启用的 memory-region 引用节点 |
|---|---|---|---:|---|---|
| hyp_mem_database_region | 0x825a0000 | 0x82600000 | 0.375 | no-map | 未见直接引用 |
| global_sync_region | 0x82600000 | 0x82700000 | 1 | no-map | ipclite |
| qdss_apps_region | 0x82800000 | 0x84800000 | 32 | reusable | tmc_modem、tmc@1004f000 |
| xbl_ramdump_region | 0x84a00000 | 0x84c00000 | 2 | no-map | 未见直接引用 |
| dsm_partition_1_region | 0x86b00000 | 0x8a200000 | 55 | no-map | 未见直接引用 |
| wlan_msa_region | 0xa6400000 | 0xa7000000 | 12 | no-map | 未见直接引用 |
| trust_ui_vm_region | 0xf3800000 | 0xf7c00000 | 68 | reusable | gh-secure-vm-loader@0 |
| oem_vm_region | 0xf7c00000 | 0xfc800000 | 76 | reusable | gh-secure-vm-loader@1 |
| llcc_lpi_region | 0xff800000 | 0xffb80000 | 3.5 | no-map | 未见直接引用 |

这里只追踪标准 memory-region 属性。没有直接引用的节点仍可能由固件或其他驱动使用。
- no-map 共 6 段，涉及 73.875 MiB，其中 1 段有启用的直接引用节点。
- reusable 共 3 段，涉及 176 MiB，其中 3 段有启用的直接引用节点。

优先核对 no-map 各段。对于 reusable 区域，仍需确认使用方是否已释放。

## 地址相交与用途

这几项同时出现在原厂固定范围和 Mu 的非 Reserv 类型条目中。
- ramoops_region 与 FD_Reserved（BsData）相交于 [0xa7000000, 0xa7100000)，共 1 MiB。
- ramoops_region 与 UEFI_FD（BsData）相交于 [0xa7100000, 0xa7400000)，共 3 MiB。
- Mu 的 XBL_Ramdump 位于 [0x81a40000, 0x81c00000)，原厂 xbl_ramdump_region 位于 [0x84a00000, 0x84c00000)。两者范围不同，不能只按名称合并。

两套启动环境的地址用途可能随阶段改变。重合本身无法证明存在同时写入。

## 动态申请与启动记录

11 项按大小申请的区域合计 390,074,368 字节。下表按允许分配的范围分类，未把申请量计入固定保留总量。

| 允许范围 | 申请字节数 |
|---|---:|
| 4 GiB 及以上 | 25,165,824 |
| 低于 4 GiB | 364,904,448 |
| 4 GiB 上下均可 | 4,096 |

两处 demura 为零值占位，/memory/reg 也为零。无法据此确定 RAM 容量或动态申请的实际地址。

下列记录来自 [旧版 21H461 的两次拍屏](../../STATUS.md) 第 153 节，不代表 iOS 27 已启动。
- 当时声明的 XNU 地址窗口 [0x8c007c000, 0xac007c000)，与 0 段原厂固定区相交，未落在 Mu 静态 DDR 表内。
- 当时观测到的 EFI 类型 4 描述符 [0xc22f1000, 0xc22f5000)，与 0 段原厂固定区相交，涉及 Mu 表项 DXE_Heap。

## 进一步核对

本机 Mu 源码中，RamManagerDxe 读取 RAM 分区，扣除已有 EFI 描述符覆盖的范围，尝试把剩余部分登记为常规内存。静态 DDR 表本身无法证明运行时可用性。

如取得同一次启动保存的完整 CFUM v1 属性，可用 [离线比对脚本](../../ios27/check_cfum.py) 检查原厂固定区与 EFI 类型 7 的交集。CFUM 只收录起点低于 4 GiB 的描述符。缺失的记录无法证明对应范围可用。高地址窗口和动态分配仍需对应的 EFI 内存图与运行时设备树。
