## 80. 复位点推进到根文件系统挂载前（2026-12-11 01:43）

### 80.1 已排除

- `pre-iokitbsd` 探针 1–3 秒复位 ⇒ 到了 `IOKitBSDInit()`；
- `IOKitBSDInit()` 本身很小（只 `IOService::publishResource` + `thread_call_allocate_with_options`），不是它。

### 80.2 `bsd_init` 的收尾

```
… utun_register_control
→ (netboot 判定)
→ vfs_mountroot()          ← 挂根文件系统（APFS）
→ mountroot_post_hook
→ load_init_program(p)     ← 拉起 launchd
```

`bsd_init` 返回后，`kernel_bootstrap_thread` 只剩 `kdebug_free_early_buf` / `serial_keyboard_init` / `vm_free_delayed_pages` / `vm_pageout()`（永不返回）。

### 80.3 这一版：在 `vfs_mountroot` 之前复位

产物：`out/vendor_boot-chenfeng-ipad-pre-mountroot.img`，`cebcd4503bd09ded…`

```bash
fastboot flash vendor_boot "E:\新建文件夹 (2)\out\vendor_boot-chenfeng-ipad-pre-mountroot.img"
fastboot boot "E:\新建文件夹 (2)\out\Mu-chenfeng-crumb2.img"
```

| 现象 | 结论 / 下一步 |
|---|---|
| 1–3 秒内复位 | 到了根挂载 → 停住在 `vfs_mountroot()` 里（APFS/UFS 等块设备）或之后（`load_init_program` 拉 launchd）→ 那时基本就是存储栈的事，要往 UFS/APFS 方向查 |
| 一直停住 | 停在 `IOKitBSDInit` 到 `vfs_mountroot` 之间（网络初始化的尾巴 / netboot 判定）→ 在这段里继续二分 |
