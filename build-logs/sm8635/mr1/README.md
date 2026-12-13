# Chenfeng MR1 内存诊断

**实机结果**　用户拍屏 1797179018562.jpg 显示 UniXNU 菜单的 no boot entry found。MR1 放在选中启动项之后的 Boot 回调里，本次未取得内存图。后续已确认手机正常启动安卓，见 [安卓只读核对](../android-20261214/android.md)。在没有启动项的环境中，重复相同镜像仍可能停在菜单。

2026-12-14 临时启动了一次。发送和 Booting 均为 OKAY，随后 Fastboot 和 ADB 均无设备。USB 状态不能证明屏幕输出或取样成功。启动前为 chenfeng、A 槽，B 槽被设备标记为不可启动。没有执行 flash、erase 或切槽。

[启动记录](fastboot-once.log) · [构建日志](build.log) · [测试记录](tests.log) · [范围定义](MemoryReviewRows.inc)

镜像 Mu-chenfeng-memory-review.img 的 SHA-256 为 `4b0ab150d4182c8ee7f84fd88314db51be34f62d96f656448c394e4f0d85721b`。解开 Android boot 镜像和压缩固件卷后核对了 MR1 标题和末行。诊断逻辑在 DarwinBoot 的 Boot 回调入口获取 EFI 内存图，统计完成后停留显示。没有继续进入 XNU。此处得到的内存图早于 ExitBootServices。

## 拍屏判读

| 列 | 含义 |
|---|---|
| TOTAL | 被检查的区间总大小，单位 KiB |
| COVER | 被 EFI 描述符覆盖的大小，单位 KiB。小于 TOTAL 表示存在未描述范围 |
| TYPE7 | 与 EfiConventionalMemory 相交的大小，单位 KiB。非零时应核对该区间的实际用途 |
| MASK | EFI 类型位图，十六进制。第 n 位表示出现了类型 n，31 位合并更大的类型 |
| RT | 1 表示存在带 EFI_MEMORY_RUNTIME 属性的相交描述符 |

01 至 09 与 [保留区报告](../memory.md) 的九段表外范围顺序一致。10 至 12 分别为 ramoops、Mu XBL_Ramdump 和 splash。13 与 14 为 21H461 旧版观测到的 EFI 区间和声明的 XNU 窗口，仅作历史地址对照。Other fixed 汇总其余 36 段与类型 7 相交的数量和字节数。

MR1 输出汇总，不能还原完整的 CFUM 二进制表。COVER 为零时不能推定内存可分配。未见 MR1 END 或出现 INVALID MAP 时，不能据此确认所有区间的状态。
