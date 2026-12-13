## 66. s4ml 没重启：死点落在 `PE_init_platform` 与 `ml_parse_cpu_topology` 之间（2026-12-11 00:05）

### 66.1 结论

`s4ml`（`_arm_init` 里 `bl _ml_parse_cpu_topology` 之后复位）**没有重启** → 内核没有回到 `ml_parse_cpu_topology` 的调用点之后。结合 s4pe 的「10 秒重启」，死点被夹在这一段：

```
PE_init_platform(FALSE, args);     ← 返回了（s4pe 证明）
boot_progress_init();
configure_timer_apple_regs();      ← 本板是空桩
wfe_timeout_configure();
wfe_timeout_init();
configure_misc_apple_boot_args();  ← 空桩
configure_misc_apple_regs(true);   ← 空桩
#if DEBUG
  SecureDTLookupEntry(NULL, "/chosen", &chosen);
  SecureDTGetProperty(chosen, "xnu_platform_stall", ...);
  platform_stall_panic_or_spin(PLATFORM_STALL_XNU_LOCATION_ARM_INIT);
#endif
  PAGE_SHIFT_CONST = ARM_PGSHIFT; ...
cpus_defeatures 解析
ml_parse_cpu_topology();           ← 没回到这里
```

### 66.2 一个重要观察：**新 ADT 把死点提前了**

旧的 ADT（62 节之前）能跑到 `AppleARMCPU` 的 panic（`AppleARMCPU.cpp:111`，有文字），那是 `ml_parse_cpu_topology` **之后**很久的事。而 62 节给 `/cpus` 和每个 CPU 节点加了 7 个属性之后，死点退回到 `PE_init_platform` 之后 —— **说明新增的 CPU 属性/`max_cpus` 很可能就是这次挂掉的原因**（内核自己的 `ml_parse_cpu_topology()` 第一次解析它们）。

### 66.3 下一步：先分清「panic 画不出字」还是「静默死循环」

`panic()` 在这个窗口里能不能画到屏上，是个关键岔路（能画 → 说明这次是 spin；不能画 → 说明是 panic 但看不见）。不用改内核，只要在 ADT 的 `/chosen` 里放一个内核自带的调试钩子：

```c
/* osfmk/kern/debug.h */
#define PLATFORM_STALL_XNU_LOCATION_ARM_INIT   (0x1ULL << 0)
#define PLATFORM_STALL_XNU_ACTION_PANIC        (0x1ULL << 7)
```

`/chosen/xnu_platform_stall = <0x81>`（=`ARM_INIT | ACTION_PANIC`）会让 `arm_init.c:396` 的 `platform_stall_panic_or_spin()` 直接 `panic("Platform stall: User requested panic")` —— 正好落在我们要探测的窗口里。

产物：`out/vendor_boot-chenfeng-ipad-stall.img`，`d328cc22ae28b059…`（panic 屏是开的）。

| 现象 | 结论 |
|---|---|
| 屏上出现 `Platform stall: User requested panic` | panic 文本在这个阶段**能**画 → 之前那次是**静默死循环**（重点怀疑 `SecureDTIterateEntries(/cpus)` 或 `ml_parse_cpu_topology()` 的解析）|
| 还是只有彩条 | 这个阶段 panic 屏画不出来 → 之前的失败也可能是 panic（看不见）；那就得靠复位探针继续夹 |
