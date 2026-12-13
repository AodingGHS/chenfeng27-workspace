## 75. ACC Fast IPI：单 CPU 下把四个 IPI 入口改成直接返回（2026-12-11 01:30）

### 75.1 现象

`cpus=1` 之后仍然是同一条 panic：

```
Platform does not support ACC Fast IPI @machine_routines.c:250
```

说明这次 IPI 不是「有别的 CPU 要踢」，而是**自 IPI**（或对未上线 CPU 发信号），只在拓扑上砍掉其它 CPU 不足以避免。

`machine_routines.c` 里一共四个 IPI 入口在 `!HAS_IPI` 时直接 panic：

| 函数 | panic 文案 |
|---|---|
| `ml_cpu_signal()` | `Platform does not support ACC Fast IPI` ← 我们撞到的这条 |
| `ml_cpu_signal_deferred_adjust_timer()` | 同上 |
| `ml_cpu_signal_deferred()` | `… IPI deferral` |
| `ml_cpu_signal_retract()` | `… IPI retraction` |

它们都带 `#if !defined(HAS_IPI) __dead2 #endif`（告诉编译器「不返回」）。

### 75.2 改法

- 去掉那 4 处 `__dead2`；
- 把 panic 改成 `if (ml_get_cpu_count() > 1) panic(...)`：**只有一个在线 CPU 时，IPI 没有意义，直接返回**（调度仍由时钟中断推进）。

### 75.3 产物

| 文件 | sha256 |
|---|---|
| pass1 内核 | `9ef089000e457925…` |
| pass2 内核（PMGR 审计通过）| `00e8943740d9e6ef…` |
| `out/vendor_boot-chenfeng-ipad-noipi.img` | `caf17a8479734ef6…`（零值 ADT + `cpus=1`）|

```bash
fastboot flash vendor_boot "E:\新建文件夹 (2)\out\vendor_boot-chenfeng-ipad-noipi.img"
fastboot boot "E:\新建文件夹 (2)\out\Mu-chenfeng-crumb2.img"
```

| 现象 | 结论 / 下一步 |
|---|---|
| IPI panic 消失，出现新的 panic | 继续；下一个大概率是 trust cache / Image4 / root device |
| 不再 panic 但也停住不动 | 说明某个调用者**依赖** IPI 才会推进（例如等待别的 CPU 响应）→ 那就得真正实现 GICv3 SGI 的 IPI 后端 |
| 出现 `ml_cpu_signal` 之外的 panic | 记录文案继续 |

### 75.4 长期

真正的 IPI 后端：`ml_cpu_signal_type()` 用 GICv3 的 `ICC_SGI1R_EL1` 发 SGI，中断向量里再分发到 `machine_routines` 的 IPI 处理函数。`ArmCpu` 驱动已经管着 GICv3 的 distributor/redistributor，可以把 SGI 部分接进内核，从而恢复 SMP；bring-up 到用户态这一步可以先单核跑。
