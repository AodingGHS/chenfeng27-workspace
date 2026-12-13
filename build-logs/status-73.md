## 73. 第三处同类 fault：`zone_create_ext` 写 `zone_security_array` → 换策略（2026-12-11 01:19）

### 73.1 新转储

```
Unexpected fault in kernel static region
at pc 0xFFFFFFF00731E1C8, lr 0xFFFFFFF00731E0D4
x24 = 0xFFFFFFF007172F9C    far = 同一个地址    esr = 0x9600004x
```

| 项 | 符号 |
|---|---|
| `pc` | `_zone_create_ext + 0x610` |
| 指令 | `strb w10, [x24]`（把 1 写进 `x24` 指向的字节）|
| `far` | `_zone_security_array + 0x34`，在内核 `__DATA_CONST` |

源码（`osfmk/kern/zalloc.c:504`）：

```c
SECURITY_READ_ONLY_LATE(zone_security_flags_t) zone_security_array[MAX_ZONES] = { ... };
```

`zone_create_ext()` 每创建一个 zone 就写这个数组；而这个数组和 `amfi` 一样是 `SECURITY_READ_ONLY_LATE`，在 `machine_lockdown()` 时被 `arm_vm_page_granular_RNX(segDATACONSTB, …)` 设成只读。

### 73.2 这是第三次同类，换策略

三处 fault 全是同一个机制：**这块板子上 kext 启动（以及它触发的运行时 zone 创建）发生在 `machine_lockdown()` 之后**，而 `__DATA_CONST` 里的 `SECURITY_READ_ONLY_LATE` 全局变量这时已经只读。Apple 的启动顺序里 kext 在 `PE_init_iokit()` 就先起来了，所以同样的代码不会撞上。

不再逐个变量打补丁，改成**把内核自己的 `__DATA_CONST` 整体保持可写**：注释掉 `arm_vm_init.c` 里 lockdown 末尾那句

```c
// arm_vm_page_granular_RNX(segDATACONSTB, segSizeDATACONST, ARM64_GRANULE_ALLOW_BLOCK);
```

仍然保留的保护：

- 内核与 kext 的**代码段** `__TEXT`/`__TEXT_EXEC` 只读（`segTEXTB` 的 RNX 不动）；
- PPL data-const、栈保护、aux KC 等其余 RNX 不动；
- 上一版对 kext `__DATA_CONST` 的放宽继续保留；
- `amfi` 指针的单独补丁变得多余，但留着无害。

### 73.3 产物

| 文件 | sha256 |
|---|---|
| pass1 内核 | `44a75cb73e5c5062…` |
| pass2 内核（PMGR 审计通过）| `724d0925ef67748b…` |
| `out/vendor_boot-chenfeng-ipad-dcwr.img` | `57d324bebb2d26a7…`（零值 ADT + panic 屏）|

```bash
fastboot flash vendor_boot "E:\新建文件夹 (2)\out\vendor_boot-chenfeng-ipad-dcwr.img"
fastboot boot "E:\新建文件夹 (2)\out\Mu-chenfeng-crumb2.img"
```

### 73.4 下一步可能撞到的新类别

`__DATA_CONST` 放开之后，剩下的只读区就是**代码段**。如果 AMFI 接下来要 patch 内核或 kext 的 **text**（它确实有 vtable patch 的行为），那就会是 `__TEXT_EXEC` 的 permission fault —— 那时就不能再靠宽权限了，得按 72.4 的方案：**把 lockdown 的「收紧权限」推迟到 kext 启动之后**，或者**把 kext 启动提前到 lockdown 之前**（查 `PE_init_iokit()` 为什么在这块板子上没把 prelink 的 kext 拉起来）。
