## 74. 三类 data-const fault 全过；新 panic：ACC Fast IPI（2026-12-11 01:25）

### 74.1 新 panic

```
Platform does not support ACC Fast IPI @machine_routines.c:250
TCR=0x0000000022a51a251a  SCTLR=0x000000003454593d
```

`machine_routines.c` 里：

```c
void
ml_cpu_signal(unsigned int cpu_mpidr)
{
#if defined(HAS_IPI)
	ml_cpu_signal_type(cpu_mpidr, ARM64_REG_IPI_RR_TYPE_IMMEDIATE);
#else
	panic("Platform does not support ACC Fast IPI");
#endif
}
```

`ml_cpu_signal_type()` 用的是 Apple 的 IMPDEF 寄存器（`S3_5_C15_C0_0` / `S3_5_C15_C0_1`，ACC Fast IPI）。我们的 BCM2837/原生配置里 `HAS_IPI` 是关的，所以走到 `else` 分支直接 panic。

也就是说：**内核在启动过程中想给另一个 CPU 发 IPI**（我们的 ADT 报了 8 个 CPU，内核就会尝试管理它们）。

### 74.2 先验证「单 CPU 能不能过去」

最小改动：加 `cpus=1` 启动参数，让 `ml_parse_cpu_topology()` 只暴露 1 个 CPU，跨 CPU 的 IPI 需求就消失了（内核不变，只重打 payload）。

产物：`out/vendor_boot-chenfeng-ipad-cpus1.img`，`dcbf8a480af7b9ad…`（零值 ADT + `cpus=1`）。

```bash
fastboot flash vendor_boot "E:\新建文件夹 (2)\out\vendor_boot-chenfeng-ipad-cpus1.img"
fastboot boot "E:\新建文件夹 (2)\out\Mu-chenfeng-crumb2.img"
```

| 现象 | 结论 / 下一步 |
|---|---|
| 不再有 ACC Fast IPI panic，出现更靠后的 panic/停止点 | 单 CPU 走通；多核留到后面用 GIC SGI 实现真正的 IPI 后端（我们的 `ArmCpu` 驱动已经管 GICv3）|
| 仍是同一条 panic（`ml_cpu_signal`）| 说明是**自 IPI**或对未初始化 CPU 发信号 → 下一步给 `ml_cpu_signal()` 加一个「单 CPU 时直接返回」的桩 |
| 出现 `processor_start` 相关错误 | 说明还有多核启动路径在跑，需要把 `processor_bootstrap` 一并压住 |

### 74.3 长期方向

真正的修法是在 `HAS_IPI` 关闭的前提下提供一个 IPI 实现：用 GICv3 的 SGI（`ICC_SGI1R_EL1`）代替 ACC Fast IPI。这样 SMP 才能开；否则就保持 `cpus=1`（对 bring-up 到用户态已经够用）。
