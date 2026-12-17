# P0-9C 后续离线分析 · 2026-12-15

## 1. 已经证实的链路

1. 候选 `vendor_boot`（`d3d13fe6…`）的 FAT32 被 60801 Mu UEFI 正确挂载：`BLOCK IO OK last=196607`、`V1 R OK bytes=469`、`CONFIG SRC external apply=OK ent=1`。
2. 菜单选择后，60801 DarwinBoot 依次经过 `08`–`15`，包括 **`14 VIDEO / MEMORY`**、**`15 BEFORE MAP`**。
3. 屏幕打印 `DARWINBOOT: inputs validated; exiting boot services`。
4. 品红块（`DarwinBreadcrumb`）出现 → `ExitBootServices` 成功；绿色小方块（`DarwinEnter`）出现 → 关闭 MMU/cache 后已执行 `br x1` 跳转内核入口。
5. 之后无 XNU `-v` 输出、无 panic、无自动重启；设备停留在静态画面，主机 adb/fastboot 不可见。
6. 已用单槽回退工具恢复原厂 `vendor_boot_a` 并成功重启安卓。

结论：**固件加载与 DarwinBoot 交付全部走通，问题边界已缩小到“XNU 入口之后、首个可见控制台输出之前”**。未证明 XNU 内部执行到任何阶段。

## 2. 离线可核对的线索

### 2.1 内核版本串差异已解释（保留原记录）

- `out/firstboot/kernel.macho`（即候选内 `170b7605…`）中同时存在两个版本串：
  - 文件偏移 `0x1b8cdb`（`__PRELINK_TEXT` 内，VA `0xfffffff0071bccdb`）：
    `Darwin Kernel Version 25.5.0: Sun Dec 13 22:56:55 UTC 2026; runner:ios-obj/DEVELOPMENT_ARM64_BCM2837`
    ——时间与私有构建 run `49175241607`（2026-12-13T22:53:23Z 启动）吻合，是本次源码构建的 XNU 自己的版本串；
  - 文件偏移 `0x404ad`（`__PRELINK_TEXT` 内，VA `0xfffffff0070444ad`）：
    `Darwin Kernel Version 27.0.0: Thu Aug 13 21:39:16 PDT 2026; root:xnu-13432.2.10~2/RELEASE_ARM64_T8140`
    ——与 24A446 原厂 kernelcache 的 `stock_reference.banner` 逐字一致，属于预链接保留的原厂内容。
- 离线日志 `kernel-bootstrap.log`（line 287/4015）记录 `GENERATE xnuVersion with version "25.5.0"`；实际构建源固定仍为 `xnu_revision=ac9718fb…`、`xnu_version=12377.121.6`、`darwin=25.5.0`。
- `prelink.log` / `loader-header.json` 的 `banner`/`stock_xnu` 取到了原厂 27.0.0 字符串，因此显示与 profile 不一致；`loader-header.json` 已有 `stock_xnu=13432.2.10`、`profile_xnu=12377.121.6`、`version_matches=false`。这是预链接内核同时含原厂 24A446 banner 与自建 25.5.0 banner 的观测口径问题，不是构建使用了 13432 源码。暂不改 profile/inputs 固定值，也不覆盖旧日志。

### 2.2 早期视频控制台本身已编入内核

- 内核二进制中存在 `video_console.c`、`video_console`、`serial_console.c` 字符串。
- 本地 XNU `pexpert/arm/pe_init.c` 的 `PE_init_platform` 会把 `boot_args->Video` 复制到 `PE_state.video`（`v_display`、`v_baseAddr`、`v_rowBytes`、`v_width`、`v_height`、`v_depth`），`PE_create_console` 在 `v_display != 0` 时走 `PE_initialize_console(..., kPEGraphicsMode)`。
- DarwinBoot 传入的 `Video` 值符合该布局：`base=0xE3940000`、`row=4944`、`width=1236`、`height=2750`、`depth=32`、`display=1`；`_v_depth` 解码后 rotate=0、scale=1。
- 因此“没有 `-v` 输出”不能简单归因为 `Video` 参数缺失，仍需区分：
  - XNU 在 `PE_create_console` 之前就停住/异常（入口、早期页表、平台初始化、缺失 prelink 桩等）；
  - 进入了 `PE_create_console` 但帧缓冲写屏/后续输出没有发生；
  - 内核实际已运行但屏幕静止（如等待根设备/panic 未打印）。

### 2.3 预链接缺失桩的早期风险

`device-repos/UniXNU-chenfeng27/package/prelink-regression.json`（1537 站点）中：

- `missing` 162 站点，集中在 `AppleARMPlatform` (13)、`AppleARMWatchdogTimer` (8)、`ApplePMGR` (8)、`AppleMobileFileIntegrity` (7)、`apfs` (64)、`IOHIDFamily` (13)、`AppleImage4` (1) 等；
- `stubbed` 1375 站点，覆盖 `AppleARMPlatform` (114)、`AppleARMWatchdogTimer` (41)、`ApplePMGR` (55)、`AppleMobileFileIntegrity` (94)、`apfs` (214)、`IOGPUFamily` (86)、`IOHIDFamily` (79) 等；
- `required_original_branches` 为空（历史替身策略推导，HANDOFF 已提示不能当作目标验证）。

初步核对（离线）：`kits/XnuPrelink/fileset_segmented.py` 表明记录中 `stubbed`/`missing` 的字典键是**被替换的未解析目标地址**、外层是调用方组件。把策略地址与候选 `kernel.macho` 符号表对照，可见目标命中早期控制台/平台/CPU 相关符号（如 `_console_ring_try_empty`、`_console_serial_test`、`_ml_parse_cpu_topology`、`IOService::callPlatformFunction`、`IOPlatformExpert` 相关方法等）；但多数调用方是预链接 kext，核心 XNU 直接调用自身函数的路径不经过这些桩。仍需结合检查点结果判断早期是否真的走到被桩影响的平台/控制台路径，不能仅凭策略计数断定故障点。

## 3. 建议的下一步（先离线，不再动手机）

1. **核对版本与源（已完成）**：见 §2.1；原构建源与候选二进制自建 banner 已确认，不改 profile/inputs 固定值。
2. **制作早期检查点内核（已完成构建与独立打包，未上机）**：
   - 远程私有仓库 run `49455831110` 构建出诊断内核 `out/firstboot-p09c-checkpoint/kernel.macho`（`5cae1089…`），离线校验 A/B/C/D 四个帧缓冲检查点标记均在；
   - 独立候选 `out/p09c-fr43eweq/vendor_boot-chenfeng-p09c-checkpoint.img`（`ff7bf9c5…`），已通过 FAT/96 块回放/4 组 ADT-TrustCache 门禁/布局打包校验；
   - 详见 `build-logs/p0-9c/checkpoint/README.md`；原 `out/firstboot/kernel.macho`（`170b7605…`）与 P0-9B 候选保持未改。
   - 第一版检查点只覆盖 MMU 开启前的 A（入口）、B（页表建立）、C（MMU 开启前）、D（页表池耗尽）；MMU 开启后的 `arm_init`/`arm_vm_init`/`PE_init_platform`/`PE_create_console` 检查点需要视本轮结果再设计（开启 MMU 后需确保帧缓冲映射可写）。
3. **核对预链接桩影响（初步）**：见 §2.3；需要结合检查点结果判断早期是否走到被桩影响的平台/控制台路径。
4. **下一轮真机（需重新授权）**：用同一 Mu 60801 + 新诊断内核候选，按同样单槽流程启动；根据帧缓冲检查点颜色/位置区分“未到入口 / 页表前失败 / MMU 开启前停住 / 页表池耗尽 / MMU 开启后失败”，再决定补丁方向。回退始终使用已验证的单槽回退工具（`--target stock` 或按现场决定）。

## 4. 当前设备与代码状态

- 设备已恢复原厂 `vendor_boot_a`（`0bf4a80a…`）并成功重启安卓；未触碰其他分区。
- 候选 `out/p09b-jk_wxey4/vendor_boot-chenfeng-p09b.img` 与 `out/firstboot/kernel.macho`（`170b7605…`）保持原样；P0-9C 的完整证据见 `build-logs/p0-9c/DEVICE-RESULT.md` 及两份设备日志。
- 新诊断候选：`out/p09c-fr43eweq/vendor_boot-chenfeng-p09c-checkpoint.img`（`ff7bf9c5…`）+ `out/firstboot-p09c-checkpoint/kernel.macho`（`5cae1089…`），仅用于定位，不算正常候选；未操作手机，下一轮真机需再次明确授权。
