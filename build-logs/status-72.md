## 72. 第二处 AMFI fault：`amfi_interface_register()` 写只读的 `amfi` 指针（2026-12-11 01:13）

### 72.1 新转储

```
Unexpected fault in kernel static region
at pc 0xFFFFFFF0078ECF58, lr 0xFFFFFFF004AB161C (AMFI)
x8 : 0xFFFFFFF0071D6000     far: 0xFFFFFFF0071D6718     esr: 0x9600004x
```

解析（注意 noctf 与 prelinked 内核的段表其实是同一套 VA，直接按段名+段内偏移映射）：

| 项 | 符号 |
|---|---|
| `pc` | `_amfi_interface_register + 0xc` |
| 指令 | `str x0, [x8, #0x718]`（x8 = `__ZTV5OSSet + 0x48` 所在页）|
| `far` | `__ZTVN11OSDextCrash9MetaClassE + 0x40`，在**内核自己的 `__DATA_CONST`** |

源码（`libkern/amfi/amfi.c`）：

```c
SECURITY_READ_ONLY_LATE(const amfi_t *) amfi = NULL;

void amfi_interface_register(const amfi_t *mfi)
{
	if (amfi) { panic("AppleMobileFileIntegrity interface already set"); }
	amfi = mfi;      /* ← fault 在这里 */
}
```

`SECURITY_READ_ONLY_LATE` 把这个指针放进 `__DATA_CONST`，**约定在 `machine_lockdown()` 之前写入**。Apple 上 AMFI 在 `PE_init_iokit()`（lockdown 之前）注册接口；这块板子上 AMFI 的 start 落在 lockdown 之后 → permission fault。

### 72.2 同一个根因的第二次

71 节那处是 AMFI 写自己 kext 的 `__DATA_CONST`，这处是 AMFI 写内核的 `__DATA_CONST` —— **都是「AMFI 起得太晚，lockdown 已经收紧权限」**。

修法（bring-up）：把 `amfi` 改成普通可写全局（不再放进 `__DATA_CONST`），同时保留 71 节的 kext data-const 放宽。

### 72.3 产物

| 文件 | sha256 |
|---|---|
| pass1 内核 | `d8ec709f290198e8…` |
| pass2 内核（PMGR 审计通过）| `7af72097125490d9…` |
| `out/vendor_boot-chenfeng-ipad-amfi-rw.img` | `21b489c6a75f1ad8…`（零值 ADT + panic 屏）|

```bash
fastboot flash vendor_boot "E:\新建文件夹 (2)\out\vendor_boot-chenfeng-ipad-amfi-rw.img"
fastboot boot "E:\新建文件夹 (2)\out\Mu-chenfeng-crumb2.img"
```

### 72.4 如果还有第三处

再出现「AMFI 写只读页」就不要再一个个打补丁了，改策略，二选一：

1. **把 `machine_lockdown()` 推迟**到 AMFI start 之后（它同时负责 `arm_vm_prot_finalize` 的释放内存和换启动栈，不能整段跳过，只能把「收紧权限」部分延后）；
2. **让 AMFI 早启动**：查为什么 `PE_init_iokit()` 在这块板子上没有把 prelink 的 kext 拉起来（很可能与我们的原生 `ArmDTPlatform` 平台专家有关）。
