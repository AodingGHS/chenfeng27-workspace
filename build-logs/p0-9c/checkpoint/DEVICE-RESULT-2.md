# P0-9C 第二轮诊断内核真机结果（2026-12-15，已授权）

## 1. 输入与执行

- 设备：`5a3e2d70`（fastboot），`product=chenfeng`、`current-slot=a`、`is-userspace=no`（与授权约束一致）。
- 第二轮诊断候选：`out/p09c2-qay62lqk/vendor_boot-chenfeng-p09c2-checkpoint.img`（100,663,296 B，SHA-256 `c3e3b37a47664d0f0342fab50684a047985be16fc7f67a851a8ca57b82077496`）。
- 临时引导 Mu：`out/Mu-chenfeng-p08-keys.img`（`fa1cea74…`，60801）。
- 日志：`build-logs/p0-9c/device-checkpoint2-20261215-122052.log`
  - `fastboot -s 5a3e2d70 flash vendor_boot_a <候选>`：`Sending OKAY`、`Writing 'vendor_boot_a' OKAY`，退出码 0。
  - `fastboot -s 5a3e2d70 boot out/Mu-chenfeng-p08-keys.img`：`Sending OKAY`、`Booting OKAY`，退出码 0。
- 未恢复原厂 `vendor_boot_a`（按用户“先不恢复，继续下一步”指示）。

## 2. 屏幕观测（用户照片确认）

照片显示顶部两组色条（按屏幕从上到下，即照片从左到右）：

- 第 0 组：品红（DarwinBreadcrumb，行 0–63）、绿色 A（64）、黄色 B（128）、红色 C（192）；
- 中间黑色缺口对应白色 D（256）未出现（页表池未耗尽）；
- 随后连续出现 E 到 U 的全部 17 条色条：
  - E 蓝（320，`SCTLR_EL1`/`isb` 后 MMU 已开启）
  - F 青（384，`APPLY_TUNABLES` 前）
  - G 橙（448，`APPLY_TUNABLES` 后）
  - H 紫（512，`arm_init` 入口）
  - I–R（576–1152，`arm_init` 中各阶段：`arm_slide_rebase_and_sign_image`、`arm_static_if_init`、`PE_init_platform(FALSE)`、`ml_parse_cpu_topology`、`cpu_bootstrap`、`kernel_startup_bootstrap`、`cpu_init`/`processor_bootstrap`、`arm_vm_init` 前）
  - S 灰（1216，`arm_vm_init` 入口）
  - T 浅蓝（1280，`arm_vm_physmap_init`/TTBR1 切换前）
  - U 棕（1344，`set_mmu_ttb_alternate(cpu_ttep)` 之后、`set_mmu_ttb(invalid_ttep)` 之前）
- 屏幕此后静止；无 `-v` 输出、无 panic、无自动重启；右下角绿色小方块仍出现。

## 3. 结论

- 第二轮证明 CPU 不仅成功开启 MMU，而且完成 `common_start` 全部后续初始化、进入 `arm_init` 并一路执行到 `arm_vm_init`，通过 `arm_vm_physmap_init` 并成功切换到新的内核页表（TTBR1 切换后 U 色条仍能通过 bootstrap TTBR0 设备映射写入）。
- 故障点缩小到 **U 之后**：`set_mmu_ttb(invalid_ttep)`/`flush_mmu_tlb` 之后的 `arm_vm_init` 尾部，或返回 `arm_init` 后的 `PE_consistent_debug_inherit`、`serial_init`、`kernel_startup_initialize_upto`、`kprintf`、`PE_create_console` 等控制台/平台初始化阶段。
- 仍未出现任何 XNU 文本输出；不能声称 XNU 启动成功。

## 4. 第三轮诊断方案（已触发构建）

- 补丁：`build-logs/p0-9c/checkpoint/p09c3-checkpoint.patch`（SHA-256 `b334fe7bb6853687f9c948e1e9561427340189fa07f8597e0819769ae3fd6cd8`），基于当前第二轮源码增加：
  - 诊断期跳过 `set_mmu_ttb(invalid_ttep)`，使 bootstrap TTBR0 的帧缓冲设备映射保持有效，以便 U 之后继续写色条；
  - V（1408，`kva_active=TRUE` 后）、W/X（`pmap_bootstrap` 前后）、Y（`arm_vm_init` 尾部）、Z（`arm_vm_init` 返回）、AA–AM（`serial_init`、`kprintf`、`PE_create_console`、`PE_init_printf`、`cpu_machine_idle_init`、`PE_init_platform(TRUE)`、`pe_arm_debug_init_early`、`cpu_timebase_init`、`PE_init_cpu`、`fiq_context_init` 前后）共 17 个新色条检查点。
- 远程私有仓库 run `49462907332`（in_progress）；结果与设备状态待后续记录。
