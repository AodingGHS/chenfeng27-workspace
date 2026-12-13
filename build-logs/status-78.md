## 78. `bsd_init` 的中段：那串 kext 加载（2026-12-11 01:39）

### 78.1 `_bsd_init` 的真实调用顺序（反汇编取出）

```
throttle_init → printf → kauth_init → … → bsd_bufferinit
sheng_pmgr_run()            ← 我们的 PMGR 桥
IOKitInitializeTime()
vfsinit()                   ← pre-vfs 探针在这里复位 ⇒ 能到这里
PE_parse_boot_argn / OSKextLoadKextWithIdentifier   ← offline-apfs / mobile-graphics / iogpu 的 kext 加载
native_apfs_probe_checkpoint / native_mobile_graphics_client_probe / native_iogpu_probe_checkpoint
proc_uuid_policy_init()
mbinit() → restricted_in_port_init() → knote_init() → eventhandler_init()
aio_init() → pthread_init() → …
```

（`native_apfs_load_probe` 这个名字在 `_bsd_init` 里没有调用点 —— 实际是 `OSKextLoadKextWithIdentifier` + `native_apfs_probe_checkpoint`，所以之前那个探针名报 `0 call(s)`。）

### 78.2 这一版：在 `proc_uuid_policy_init` 之前复位

也就是「那串 kext 加载」之后、`mbinit` 之前：

```
entry_probe_reset_after = "_proc_uuid_policy_init"
entry_probe_reset_in    = "_bsd_init"
entry_probe_reset_before = true
```

产物：`out/vendor_boot-chenfeng-ipad-pre-procuuid.img`，`13efb8bf559f9c06…`

```bash
fastboot flash vendor_boot "E:\新建文件夹 (2)\out\vendor_boot-chenfeng-ipad-pre-procuuid.img"
fastboot boot "E:\新建文件夹 (2)\out\Mu-chenfeng-crumb2.img"
```

| 现象 | 结论 / 下一步 |
|---|---|
| 1–3 秒内复位 | 那串 kext 加载**走完了** → 停住在 `proc_uuid_policy_init`/`mbinit`/`knote_init`/… 及更后面 → 继续往后切 |
| 一直停住 | 停住在那串 **kext 加载**里（`OSKextLoadKextWithIdentifier` 加载 apfs / mobile-graphics / iogpu）→ 下一步改用启动参数关掉这些加载（`offline-apfs-load=0` 等）验证 |
