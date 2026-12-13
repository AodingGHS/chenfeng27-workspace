## 82. 网络初始化段：ether/loop 已过；下一个嫌疑 `inittodr()`（RTC）（2026-12-11 01:47）

### 82.1 已知

- `pre-iokitbsd`（`IOKitBSDInit` 前）→ 1–3 秒复位；
- `pre-mountroot`（`vfs_mountroot` 前）→ 停住；
- `pre-ether`（`ether_family_init` 前）→ 1–3 秒复位 ⇒ `dtrace_postinit`、`loopattach` 都过了。

⇒ 停住点在 `ether_family_init()` 到 `vfs_mountroot()` 之间。这段的完整顺序：

```
ether_family_init → cfil_init → pkt_mnglr_init → utun_register_control
→ ipsec_init → netsrc_init → nstat_init → mptcp_control_register → rvi_init
→ if_redirect_init → kctl_test_init
→ net_init_run()        ← 通知等待网络栈的客户端
→ inittodr(0)           ← 读 RTC 初始化时间（★ 最可疑：RTC 硬件无响应时会死等）
→ setconf()
→ vfs_mountroot()
```

### 82.2 这一版：在 `inittodr` 之前复位

产物：`out/vendor_boot-chenfeng-ipad-pre-inittodr.img`，`731eede6e9d322b1…`

```bash
fastboot flash vendor_boot "E:\新建文件夹 (2)\out\vendor_boot-chenfeng-ipad-pre-inittodr.img"
fastboot boot "E:\新建文件夹 (2)\out\Mu-chenfeng-crumb2.img"
```

| 现象 | 结论 / 下一步 |
|---|---|
| 1–3 秒内复位 | 网络栈整段初始化都过了 → 停住在 `inittodr`（RTC）或其后 → 下一步查 RTC：`inittodr` 里 `PE_get_datetime`/`clock_get_calendar` 走的是哪个驱动、有没有超时 |
| 一直停住 | 停在 `ether_family_init` … `net_init_run` 之间 → 继续二分（下一个点 `_net_init_run`）|
