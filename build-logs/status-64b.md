### 64.4 确认：10 秒重启 = stage-3 探针打的

用户确认「10 秒重启」。这就把 63 节的两个可能性排除了一个：

- `rst10` 的 stage-3 cave 就挂在 `MMU_ENABLE_VA + 0x20`（`mov x0, #0x300000`，CPACR 设置那条），它先等 10 秒再 `smc` 复位。**10 秒后自动重启 = 这条 cave 执行了** → 说明
  1. `msr SCTLR_EL1, x0` 真的把 MMU 打开了（stage-2 cave 执行了 msr 才跳到 +4）；
  2. 从 +4 到 +0x20 这几条指令（`isb`、SCTLR 比较、`bne .`）没有出事；
  3. 计时器（`cntpct_el0`）和 SMC 复位通路在 EL1 下可用。

- 所以死点**不在 MMU 打开那一瞬**，而在 `MMU_ENABLE + 0x20` 之后：`common_start` 的尾巴（CPACR_EL1、TPIDR_EL1、MDSCR/APPLY_TUNABLES、`add x0, x20, x22; sub x0, x0, x23; ret` 跳 `arm_init`），或者 `arm_init` 的前半段（`arm_slide_rebase_and_sign_image` 的整份 kernel collection 重定位/签名、`wfe_timeout_init`、`pmap_clear_user_ttb`、`cpu_init`…）。

下一步就是 64.2 的 `s4pe`：把复位点放到 `bl _PE_init_platform` 之后。

- 10 秒重启 → 走到 `PE_init_platform` 了，死点在它之后；
- 不重启 / 立刻重启 → 死在 `arm_init` 前半段，继续用 `_cpu_init` / `_serial_init` / `_pmap_clear_user_ttb` 这些同层符号往前夹。
