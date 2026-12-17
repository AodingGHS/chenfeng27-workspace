# P0-9B.1 · 候选内存布局离线验证

2026-12-15。只读离线检查，未重打包镜像、未连接或操作手机、未上传文件。

复跑（工作区根目录，WSL）：

```bash
python3 -B diagnostics/p09b/layout_check.py
```

输出到新的 `out/p09b-layout-<随机>/`，包含 `report.json`、7 个临时 ADT 变体和生成的 `layout.inc`。最后一行 `PASS <目录>` 表示所有用例符合预期。

## 做了什么

- 输入直接来自已核对的 P0-9B 成品 `out/p09b-jk_wxey4/vendor_boot-chenfeng-p09b.img`（SHA-256 `d3d13fe6…`）：经 fork 的 `vendor_boot.parse` + `ramdisk.decode` 解出 FAT，`fsck.fat -n`，`mcopy` 回读四个文件并核对清单摘要。不使用 `out/firstboot` 下的旧同名文件。
- 通过 `diagnostics/p08/check.sh` 重建 60801 源码树，校验 `DarwinBoot.c`/`WindowSize.h` 摘要与 P0-9B 清单一致。
- `layout_host.c` 从该源码树**原样抽取** `ParseKernelHeader`、`ParseKernel`、`AdtNode`、`PlaceImage` 和 `DARWIN_WINDOW_RESERVE`，用 GCC + UBSan/bounds 编译。主机适配器只负责读文件、调用这些函数、用带溢出检查的公式复核结果。
- `layout_check.py` 负责 ADT 变体构造、描述符假设、DRAM/保留区/窗口余量门禁与汇总。

## 字段来源

| 字段 | 来源 |
|---|---|
| kernel / ADT / TrustCache | 成品 FAT 回读，摘要与 P0-9B 清单一致：内核 93,683,712 B `170b7605…`；ADT 10,604 B `e2a0a007…`；集合 91,736 B `d716524c…` |
| 窗口大小 | 60801 `AdtNode` 读取 `/chosen/darwinboot-memory-size`；缺省 `WINDOW_SIZE = SIZE_256MB`；显式值经 `DarwinWindowSizeValid` 检查 |
| 物理起点 | 60801 `AllocateWindow` 候选公式 `align_up(descriptor_start, 2 MiB) + (Kernel.Base & (2 MiB - 1))` |
| 布局 | 60801 `PlaceImage(Address, Kernel, TreeSize=len(ADT), RamdiskBytes=0, TrustCacheSize=91736, AddonSize, PolicySize)` |
| 描述符假设 | 历史 MR3 单条 type-7 描述符 `[0x8c0000000, 0xb00000000)`，`first_android_reservation=0xaeef00000`（`ios27/check_mr3.py measure_mr3()`，非运行时内存图） |
| 显式/排除模式变体 | 由 Python 对候选 ADT 的 `/chosen` 增加 `darwinboot-memory-size`（以及 16 字节全零 `darwinboot-memory-excluded`），序列化前确认原 ADT 可逐字节往返 |

## 正向示例（`示例可放下，运行时待证`）

均使用 MR3 描述符起点假设 `0x8c0000000`；`Kernel.Base=0xfffffff007004000`，`Entry=0xfffffff00ad82488`，10 个段。

| 用例 | 窗口 | 起点 | Args / Tree / TrustCache | Used | Head | 结论 |
|---|---:|---:|---|---:|---:|---|
| `candidate_default_256m`（候选原样） | `0x10000000` (256 MiB) 默认 | `0x8c0004000`，末端 `0x8d0004000` | `0x8c595c000` / `0x8c595d000` / `0x8c5960000` | `0x5974000` (89.5 MiB) | — | 示例可放下；`Used <= 254 MiB`，余量 `0xa48c000`；`TopOfKernelData=0x8c5978000` |
| `candidate_explicit_256m` | 显式 256 MiB | 同上 | 同上 | 同上 | — | 同默认分支结果一致 |
| `candidate_explicit_512m` | 显式 512 MiB | `0x8c0004000`，末端 `0x8e0004000` | 同上 | 同上 | — | 示例可放下 |
| `candidate_excluded_512m` | 显式 512 MiB + `darwinboot-memory-excluded` | 同上 | 同上 | 同上 | `0x7974000` | 走 `AllocateSpan` 头部分支；Head 余量 `0x1868c000` |

说明：候选 ADT 的 `/chosen` 只有 `dram-base=0x8c0000000`、`dram-size=0x200000000`，不含 `darwinboot-memory-size`/`-excluded`，所以 60801 默认选 256 MiB 连续窗口分支。该窗口末端 `0x8d0004000` 距 ADT DRAM 末端 `0xac0000000` 还有 `0x1efffc000`；距 MR3 已知首个保留区 `0xaeef00000` 更远。

## 反向用例（全部 `已拒绝`）

| 用例 | 预期/实际原因 | 关键数值 |
|---|---|---|
| `counterexample_old_8gib_model`（ADT 显式 8 GiB） | `dram_range_exceeded` | 窗口 `[0x8c0004000,0xac0004000)`，DRAM 末端 `0xac0000000`，**超出 `0x4000` (16 KiB)**，复现旧模型反例 |
| `explicit_128mib_below_parser_minimum` | `adt_parse` | 128 MiB 低于 `DarwinWindowSizeValid` 的 256 MiB 下限 |
| `explicit_window_unaligned` | `adt_parse` | `0x10001000` 非 2 MiB 对齐 |
| `explicit_16gib_beyond_dram` | `dram_range_exceeded` | 16 GiB 超过 8 GiB DRAM 范围 |
| `reserved_overlap_simulated` | `reserved_overlap` | 合成保留区 `[0x8d0000000,0x8d0010000)` 与窗口 `[0x8cc004000,0x8dc004000)` 相交 |
| `descriptor_too_small` | `descriptor_too_small` | 128 MiB 描述符放不下 256 MiB 窗口 |
| `no_descriptor` | `no_descriptor` | `desc_end == desc_start` |
| `addon_too_large` | `used_exceeds_window` | 254 MiB addon 使 `Used > WindowSize - 2 MiB` |
| `policy_size_overflow` | `overflow` | `PolicySize=0xfffffffffffff000` 触发加法/对齐回绕检测 |
| `descriptor_start_overflow` | `overflow` | 描述符起点 `0xfffffffffffff000` 对齐溢出 |
| 4 个 `mismatch_cases` | `digest_mismatch` | 对四个回读文件逐一篡改摘要，全部被 `check_payload_hashes` 拒绝 |

## 结论与边界

- 所有 14 个布局用例与 4 个错配用例符合预期（4 个示例可放下，10 个被拒绝，4 个摘要错配被拒绝）。
- 这只证明：在 **MR3 描述符起点假设** 下，60801 的 `PlaceImage` 能把当前候选内核、ADT（10,604 B）、TrustCache（91,736 B）放进默认 256 MiB 窗口；显式 512 MiB 及 excluded 头部模式在相同假设下也能放下。
- **未证明** 运行时 UEFI 内存图中存在该连续空闲区、固件真的会分配到 `0x8c0004000`、该区间不落入运行时保留区、256 MiB 足够走到 XNU、XNU 对内存字段的实际要求或 GOP/视频交接。运行时 `AllocateWindow` 的结果仍是待证项。
- 保留 P0-9C 暂停：查看或操作真机前需用户重新明确授权；下一步另见 `HANDOFF-P09B.md` 第 6 节。
