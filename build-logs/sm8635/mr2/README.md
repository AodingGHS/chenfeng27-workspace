# MR2 内存诊断

## 2026-12-14 实机结果

在 chenfeng A 槽核对镜像和设备后，[一次临时启动](fastboot-once.log)成功，未刷写、切槽或启动 XNU。照片 `1797183153803.jpg` 包含 01 至 17 行、其余区间汇总和 MR2 END。原图 SHA-256 为 `bf6b255c85fee07e9976c3b7c646e2fc151ded4c9fcb3b6097fe383db65f582d`。

[拍屏转录](photo.txt) · [逐行地址和字节数](result.json) · [安卓实测](../android-20261214/root-memory.md)

**原厂 47 段固定区中有 8 段共 249.5 MiB 被 Mu 在进入菜单前标为常规内存。** 下表只统计 Mu 静态表外的 9 段。地址按左闭右开区间表示。MASK 是十六进制位图，0x80 表示只含类型 7。17 行均未见 EFI 运行时属性。

| 行 | 名称 | 起点 | 终点 | 安卓标记 | MiB | 菜单前 EFI |
|---|---|---|---|---|---:|---|
| 01 | HYP | 0x825a0000 | 0x82600000 | no-map | 0.375 | 无描述符 |
| 02 | SYNC | 0x82600000 | 0x82700000 | no-map | 1 | 类型 7 |
| 03 | QDSS | 0x82800000 | 0x84800000 | reusable | 32 | 类型 7 |
| 04 | XBL-DT | 0x84a00000 | 0x84c00000 | no-map | 2 | 类型 7 |
| 05 | DSM | 0x86b00000 | 0x8a200000 | no-map | 55 | 类型 7 |
| 06 | WLAN | 0xa6400000 | 0xa7000000 | no-map | 12 | 类型 7 |
| 07 | TRUSTUI | 0xf3800000 | 0xf7c00000 | reusable | 68 | 类型 7 |
| 08 | OEM | 0xf7c00000 | 0xfc800000 | reusable | 76 | 类型 7 |
| 09 | LLCC | 0xff800000 | 0xffb80000 | no-map | 3.5 | 类型 7 |

5 段 no-map 共 73.5 MiB，3 段 reusable 共 176 MiB。两类都不能凭这次采样认定已释放。HYP 的 384 KiB 未被描述，排除在可用范围之外。建议在确认设备和固件使用方前，移植时先排除全部 9 段。这里未改动分配器。安卓与 Mu 分次启动，结果证明分类有差异，无法证明同时占用或覆盖。

## 其余范围

| 行 | 观察结果 | 对移植的意义 |
|---|---|---|
| 10 | RAMOOPS 4 MiB，MASK 0x10 | 属于引导服务数据，若需跨重启保留日志，不能仅靠本次类型判断 |
| 11、12 | XBL-MU 1.75 MiB、SPLASH 43 MiB 均为类型 0 | Mu 的 XBL 区间与第 04 行原厂区间不同 |
| 13 | OLD-EFI 16 KiB，MASK 0x18 | 同时含引导服务代码和数据，未显示各自长度 |
| 14 | OLD-XNU 8192 MiB 全为类型 7 | 历史窗口 [0x8c007c000, 0xac007c000) 与本次安卓 58 段无交集，未验证 27.0.1 实际装载 |
| 15 | DEMURA 43 MiB 全为类型 0 | 与 SPLASH 地址不同，和下两行有重叠 |
| 16 | AND-CMA 32 MiB 中 14 MiB 为类型 7 | 剩余 18 MiB 落入 DEMURA |
| 17 | AND-TA 52 MiB 中 27 MiB 为类型 7 | 剩余 25 MiB 落入 DEMURA |

16、17 两行合计 84 MiB，包含 41 MiB 常规内存和 43 MiB 保留内存。第 15 行不能再加一次。其余 36 段固定区合计 0 字节命中类型 7，屏幕没有给出它们各自的覆盖率与类型。

MR2 仅保存了区间统计。下一步需对照加载器实际选择的物理范围与退出引导服务前最后一次有效内存图，核对内核、启动参数和设备树的占用。参见 [UEFI 2.10 引导服务规范](https://uefi.org/specs/UEFI/2.10/07_Services_Boot_Services.html?highlight=startimage)。

## 离线复核

在项目根目录运行 `python -B ios27/check_mr2.py` 重建 result.json。脚本校验了范围表和安卓报告的哈希、行号、大小、类型掩码、重叠量和汇总行。人工抄录仍可能有误，脚本不对照片做 OCR。WSL 运行 `python3 -B -m unittest discover -s ios27 -p 'test_*.py' -v`，15 项通过。

## 构建记录

本地镜像 Mu-chenfeng-memory-review2.img 的 SHA-256 为 `4ca818c3ca8a083ca4b6ae95582a5b5b2520e83b878b4eb3ee664157355db668`。[日志](build.log) 已记录应用和压缩固件卷的标记校验。[主机测试](tests.log) 包含边界和 Demura 相交量检查。构建命令为 `wsl.exe -e bash scripts/build-memory-review.sh --mr2`，只改独立副本。

MR2 在 UniXNURun 完成界面初始化后、进入菜单前采样，预计持续显示 120 秒。无需选中系统启动项。随后进入不自动倒计时的菜单。若只看到菜单，尚不能确认采样结果。采样时尚未退出 EFI 引导服务。

01 至 14 沿用 [MR1 列定义](../mr1/README.md)。15 为 Mu Display_Demura，16 和 17 为 [本次安卓实测](../android-20261214/root-memory.md) 的 linux,cma 和 qseecom_ta_region。15 与后两段分别重合 18 和 25 MiB，不能重复计数。COVER 为零代表没有描述符，不能当作空闲。TYPE7 表示取样时常规内存的交集，单位 KiB。各行[区间定义](MemoryReviewRows.inc)使用左闭右开区间。
