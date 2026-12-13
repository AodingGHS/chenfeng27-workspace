## 77. 停住在 `bsd_init` 内部：二分到 `vfsinit`（2026-12-11 01:37）

### 77.1 已知

- `pre-bsd` 探针（在 `bsd_init` 调用点前复位）：**1–3 秒内复位** → 内核确实走到了 `bsd_init()`；
- `noipi` 版（无探针）停住不 panic → **停住在 `bsd_init()` 内部**，与 IPI 无关。

### 77.2 `bsd_init` 里的可疑点

按顺序：

| 步骤 | 备注 |
|---|---|
| `throttle_init` / `dev_kmem_init` / `kauth_init` / `process_name` / `fdt_init` | 纯内核初始化 |
| `bsd_bufferinit()` | 起 `bcleanbuf_thread` |
| **`sheng_pmgr_run()`** | 我们的 PMGR 桥，会跑 Apple 的 PMGR nub —— **最可疑** |
| `IOKitInitializeTime()` | 时间源 |
| **`vfsinit()`** | 文件系统 |
| `native_apfs_load_probe()` / `native_mobile_graphics_load_probe()` / `native_iogpu_load_probe()` … | 项目自己的探针代码（可能含等待/循环）|

### 77.3 这一版：在 `vfsinit` 调用点前复位

```
entry_probe_reset_after = "_vfsinit"
entry_probe_reset_in    = "_bsd_init"
entry_probe_reset_before = true
```

产物：`out/vendor_boot-chenfeng-ipad-pre-vfs.img`，`47525559401f9b67…`

```bash
fastboot flash vendor_boot "E:\新建文件夹 (2)\out\vendor_boot-chenfeng-ipad-pre-vfs.img"
fastboot boot "E:\新建文件夹 (2)\out\Mu-chenfeng-crumb2.img"
```

| 现象 | 结论 / 下一步 |
|---|---|
| 彩条后 1–3 秒内复位 | 走到了 `vfsinit` → 停住在 `vfsinit` 之后（`native_*_probe` / `mbinit` / `socketinit` …）→ 下一步探 `_native_apfs_load_probe` |
| 一直停住、不复位 | 停住在 `bsd_init` 前段：优先查 **`sheng_pmgr_run()`**（Apple PMGR nub 可能在等硬件），其次 `IOKitInitializeTime` / `bsd_bufferinit` |
