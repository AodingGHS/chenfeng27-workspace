## 71. 进 kext 世界后的第一个 fault：AMFI 写自己只读的 `__DATA_CONST`（2026-12-11 01:06）

### 71.1 零值 ADT 的效果

`zeros2` 版（零值 ADT + panic 屏）刷上去后：

- **`"CPU configuration in device tree is invalid"` 不再出现** → 零值 ADT 同时过了内核的 `ml_parse_cpu_topology()` 和 AppleARMCPU 的校验；
- 内核继续跑到 kext 世界，然后打出了**内核自己的异常转储**（不是我们的探针屏）：

```
Unexpected fault in kernel static region
at pc 0xFFFFFFF004AB4B5C, lr 0xFFFFFFF004AB4B58 (saved state: ...)
x0..x30 / pc / sp / far / cpsr / esr 全量寄存器
TCR=0x0000000022a51a251a  SCTLR=0x000000003454593d
```

这说明**内核控制台已经能输出**，以后 panic/异常都自带现场。

### 71.2 定位

| 项 | 值 |
|---|---|
| `pc` | `0xFFFFFFF004AB4B5C` → `com.apple.driver.AppleMobileFileIntegrity` `__TEXT_EXEC + 0xAB5C` |
| 指令 | `str wzr, [x20, #2508]`（x20 = `0xFFFFFFF005CFC000`）|
| `far` | `0xFFFFFFF005CFC9CC` = x20 + 0x9CC → **同一 kext 的 `__DATA_CONST + 0x1F0C`** |
| `esr` | `0x9600004F` → EC=0x25（同 EL data abort）、WnR=1（**写**）、DFSC=0x0F（**permission fault, level 3**）|

结论：**AMFI 在往自己 `__DATA_CONST` 里的一个全局变量写 0，而这块已经被设成只读**。

### 71.3 根因与修法

XNU 在 `arm_vm_prot_finalize()`（由 `machine_lockdown()` 调用）里收紧 kext 只读数据：

```c
/* tighten permissions on kext read only data and code */
arm_vm_page_granular_RNX(segPRELINKTEXTB, segSizePRELINKTEXT, ARM64_GRANULE_ALLOW_BLOCK);
arm_vm_page_granular_RNX(segPLKDATACONSTB, segSizePLKDATACONST, ARM64_GRANULE_ALLOW_BLOCK);
```

在 Apple 的启动顺序里 AMFI 的 start 发生在 `PE_init_iokit()`（早于 `machine_lockdown()`），所以它写 data-const 时还是可写的；我们这块板子上 AMFI 的 start 落在 lockdown 之后，于是 permission fault。

bring-up 阶段的修法：**先不收紧 kext data-const**（把第二条 `arm_vm_page_granular_RNX(segPLKDATACONSTB, …)` 注释掉），kext 代码段（`segPRELINKTEXT`）照旧只读。

### 71.4 产物

| 文件 | sha256 |
|---|---|
| pass1 内核 | `a9c8812e6306b503…` |
| pass2 内核（PMGR 审计通过）| `2fc984998a3b3494…` |
| `out/vendor_boot-chenfeng-ipad-kdata.img` | `25d0c2ca39009107…`（零值 ADT + panic 屏）|

```bash
fastboot flash vendor_boot "E:\新建文件夹 (2)\out\vendor_boot-chenfeng-ipad-kdata.img"
fastboot boot "E:\新建文件夹 (2)\out\Mu-chenfeng-crumb2.img"
```

| 现象 | 结论 |
|---|---|
| 同一条 AMFI fault 消失，出现新的 panic/停止点 | 修对了，按新文案继续 |
| 还是 `str wzr` 那条 fault | 说明还有别的地方把该页设成只读（或页表属性没跟着改）→ 下一步查 `arm_vm_page_granular_RNX` 之外的保护路径 |
| 出现 `AMFI: No PMGR?` 之类 | 那是 AMFI 与 PMGR 桥的交互，属于下一层 |
