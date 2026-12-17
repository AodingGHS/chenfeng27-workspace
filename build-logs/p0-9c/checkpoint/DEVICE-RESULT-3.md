# P0-9C 第三轮诊断内核真机结果（2026-12-15，已授权）

## 1. 输入与执行

- 设备：`5a3e2d70`（fastboot），`product=chenfeng`、`current-slot=a`、`is-userspace=no`。
- 第三轮候选：`out/p09c3-pe6jk4ht/vendor_boot-chenfeng-p09c3-checkpoint.img`（100,663,296 B，SHA-256 `7c4f3f0b79b291d824ed537b7e3a3072bfb61e828f2adc32b71d26638ef2ab66`）。
- 第三轮内核：`out/firstboot-p09c3-checkpoint/kernel.macho`（93,700,096 B，SHA-256 `de957d7d0e732cd278edff3fe2b0d34c46184ded9d568d29e2df7b3d833c1090`，CI `PlaceImage` PASS）。
- 临时引导 Mu：`out/Mu-chenfeng-p08-keys.img`（`fa1cea74…`，60801）。
- 日志：`build-logs/p0-9c/device-checkpoint3-20261215-124505.log`
  - 只读核对 `product=chenfeng`、`current-slot=a`、`is-userspace=no`（退出码 0）。
  - `flash vendor_boot_a`：`Sending OKAY`、`Writing 'vendor_boot_a' OKAY`，退出码 0。
  - `fastboot boot out/Mu-chenfeng-p08-keys.img`：`Sending OKAY`、`Booting OKAY`，退出码 0。
- 未恢复原厂 `vendor_boot_a`。

## 2. 屏幕观测（用户照片确认）

照片显示左侧色条从顶部一直延伸到底部附近，色条顺序与调色板一致：

- 顶部品红（DarwinBreadcrumb）后依次绿 A、黄 B、红 C；黑色缺口 D（白色未出现）。
- 随后 E–U（17 条）全部出现（第二轮已验证到棕色 U，本轮保持）。
- 本轮继续向下新增的 V–AM（仍在左侧列）全部出现，包括棕色 U 之后的：
  - V 玫红（1408，`kva_active=TRUE` 后，TTBR0 诊断期保留）
  - W 亮绿（1472，`pmap_bootstrap` 前）、X 蓝（1536，`pmap_bootstrap` 后）
  - Y 珊瑚粉（1600，`arm_vm_init` 尾部）
  - Z 金黄（1664，`arm_vm_init` 返回）
  - AA 青绿（1728，`PE_consistent_debug_inherit` 后）
  - AB 紫（1792，`serial_init` 后）
  - AC 橙（1856，`kernel_startup_initialize_upto(STARTUP_SUB_KPRINTF)` 后）
  - AD 薄荷绿（1920，`kprintf("kprintf initialized")` 后）
  - AE 深粉（1984，`PE_create_console` 前）
  - AF 浅蓝（2048，`PE_create_console` 后）
  - AG 黄绿（2112，`PE_init_printf(FALSE)` 后）
  - AH 粉红（2176，`cpu_machine_idle_init(TRUE)` 后）
  - AI 紫罗兰（2240，`PE_init_platform(TRUE)` 后）
  - AJ 桃色（2304，`pe_arm_debug_init_early` 后）
  - AK 水蓝（2368，`cpu_timebase_init(TRUE)` 后）
  - AL 兰紫（2432，`PE_init_cpu` 后）
  - AM 淡紫粉（2496，`fiq_context_init(TRUE)` 后）
- 屏幕没有 `-v` 文本、无 panic、无自动重启；右下绿色小方块保持。

## 3. 结论

- 第三轮证明内核执行已贯穿 `arm_vm_init`（含 `pmap_bootstrap` 及返回）、`serial_init`、`kernel_startup_initialize_upto(STARTUP_SUB_KPRINTF)`、`kprintf`、`PE_create_console`、`PE_init_printf`、`cpu_machine_idle_init`、`PE_init_platform(TRUE)`、`pe_arm_debug_init_early`、`cpu_timebase_init`、`PE_init_cpu`、`fiq_context_init`，到达 `arm_init` 末尾（AM 之后仅剩 `__stack_chk_guard = early_random()` 与 `machine_startup(args)`）。
- 仍未看到任何 XNU 文本输出；可能是停在 AM 之后的 `machine_conf()`/`kernel_bootstrap()`，也可能已进入 `kernel_bootstrap()` 但视频控制台文字输出路径未真正绘制（`gc_enabled` 可能为 FALSE；`-v` 日志在视频控制台初始化前不可见）。
- 仍未恢复原厂；设备保持静止画面。

## 4. 第四轮诊断方案（已触发构建）

- 补丁：`build-logs/p0-9c/checkpoint/p09c4-checkpoint.patch`（SHA-256 `1bb4c5b8ebd64b404f6d344c7a17e40986ca9a886aa8435eadd2ce916c1777bd`），在第三轮基础上：
  - 保留左侧色条，新增第二列（屏幕列 640 起、512 像素宽）右侧色条，避免占满行空间；
  - 右侧标记 P1（`machine_startup` 前 guard 后）、P2/P3（`machine_startup` 入口、`machine_conf` 后）、P4–P15（`kernel_bootstrap` 入口、`version` printf 前后、`scale_setup`、`vm_mem_bootstrap`、startup OSLOG、`console_init`、startup MACH_IPC、`PMAP_ACTIVATE_KERNEL`、`machine_init`、`clock_init`、`thread_init`、`kernel_thread_create` 后）；
  - 在 `video_console.c` 的 `vcputc_options` 首次进入（P16 玫红）与首次实际绘制（P17 青，条件 `gc_initialized && gc_enabled`）增加右侧标记，用于区分“printf 未到达/挂住”与“printf 到达但视频控制台未启用绘制”。
- 远程私有仓库 run `49466118382`（in_progress）；等构建完成后校验、打包并上机验证。
