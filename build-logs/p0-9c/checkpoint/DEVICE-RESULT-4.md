# P0-9C 第四轮诊断内核真机结果（2026-12-15，已授权）

## 1. 输入与执行

- 设备：`5a3e2d70`（fastboot），`product=chenfeng`、`current-slot=a`、`is-userspace=no`。
- 第四轮候选：`out/p09c4-5blfyvxq/vendor_boot-chenfeng-p09c4-checkpoint.img`（100,663,296 B，SHA-256 `24adf52c9f370d69da1a98739b8074351ed1dce5e3422c3fc81c5381d759d704`）。
- 第四轮内核：`out/firstboot-p09c4-checkpoint/kernel.macho`（93,700,096 B，SHA-256 `db145dcbb491b68adeb53dea61ee905a31ee7f0e620cd8df1477bd21b26d03d6`，CI `PlaceImage` PASS；亦包含 `_p09c_fb_bar2`）。
- 临时引导 Mu：`out/Mu-chenfeng-p08-keys.img`（`fa1cea74…`，60801）。
- 日志：`build-logs/p0-9c/device-checkpoint4-20261215-130838.log`
  - 只读核对 `product=chenfeng`、`current-slot=a`、`is-userspace=no`（退出码 0）。
  - `flash vendor_boot_a` 与 `fastboot boot out/Mu-chenfeng-p08-keys.img` 均 `OKAY`，退出码 0。
- 未恢复原厂 `vendor_boot_a`。

## 2. 屏幕观测（用户照片确认）

- 左侧原 A–AM 色条栈仍在（背景较完整）。
- 屏幕右侧第二列 P 系列色条（列 640 起）从上到下可见：
  - P1 白（64）、P2 青（128）、P3 橙（192）、P4 品红（256）、P5 黄（320）、P6 红（384）、P7 蓝（448）、P8 青（512）、P9 橙（576）、P10 紫（640）、P11 翠绿（704）、P12 黄绿（768）、P13 琥珀（832）、P14 淡紫（896）、P15 天蓝（960）；
  - 随后跳过一格（行 1024 无标记），在底部出现 **P16 品红（1088）**；
  - **P17 青（1152）未出现**。
- 屏幕仍无 `-v` 文本、`Darwin Kernel Version` 输出或 panic。

## 3. 结论

- P1–P15 证明：`arm_init` 的 `machine_startup`/`machine_conf` 已通过，`kernel_bootstrap` 已从入口执行到 `version printf` 返回、`scale_setup`、`vm_mem_bootstrap`、`kernel_startup_initialize_upto(STARTUP_SUB_OSLOG)`、`console_init`、`kernel_startup_initialize_upto(STARTUP_SUB_MACH_IPC)`、`PMAP_ACTIVATE_KERNEL`、`machine_init`、`clock_init`、`thread_init`、`kernel_thread_create` 均完成；XNU 已深入启动流程，并非停在入口或 MMU。
- P16 出现说明 `vcputc_options` 至少被调用过一次；但 P17 未出现，说明调用时 `gc_initialized && gc_enabled` 为假，视频控制台文字路径未实际绘制（这与无 `-v` 文本一致）。
- P15 之后 `kernel_bootstrap` 还有 `thread_deallocate`/`load_context`，`kernel_bootstrap_thread` 还有 idle/scheduler/IOKit 等大量阶段；由于文字输出尚未启用，下一轮应强制启用视频文字输出并继续标记这些阶段。

## 4. 第五轮诊断方案（已触发构建）

- 补丁：`build-logs/p0-9c/checkpoint/p09c5-checkpoint.patch`（SHA-256 `8b820d683d95aec34dc1a3b69d17957b14faaf1144ce692d66865b6d2863672e`）：
  - 在 `video_console.c` 增加诊断函数 `p09c_force_text_console()`：初始化 `vm_initialized=TRUE`，将 `gc_graphics_boot=FALSE`，调用 `gc_enable(TRUE)` 并设置 `gc_acquired=TRUE`，强制文字控制台启用（调用点放在 `console_init()` 之后，确保 VM/kalloc 可用）；
  - 在 `kernel_bootstrap` 中调用后打印测试行 `P09C text console enabled`，并继续在 `kernel_bootstrap` 后段、`kernel_bootstrap_thread` 各阶段增加右列 P18–P31 色条检查点。
- 远程私有仓库 run `49469203820`；下载改用 **FluxDown** 本地 API（127.0.0.1:17800/jsonrpc，aria2.addUri，多连接分段）。
