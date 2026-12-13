## 79. `bsd_init` 再往前：复位点在 `IOKitBSDInit` 前（2026-12-11 01:40）

### 79.1 已知

- `pre-vfs`（`vfsinit` 前）→ 1–3 秒复位 ⇒ 到了 `vfsinit`；
- `pre-procuuid`（`proc_uuid_policy_init` 前）→ 1–3 秒复位 ⇒ **那串 kext 加载全部走完**。

### 79.2 `proc_uuid_policy_init` 之后的顺序

```
proc_uuid_policy_init → mbinit → restricted_in_port_init → knote_init → eventhandler_init
 → aio_init → pthread_init → pshm_cache_init → psem_cache_init
 → nwk_wq_init → dlil_init → socketinit → domaininit → iptap_init → flow_divert_init
 → skywalk_init → necp_init → netagent_init → memorystatus_freeze_init → memorystatus_init
 → sysctl_mib_init → kminit
 → IOKitBSDInit()        ← BSD 侧 IOKit 启动/驱动匹配（UFS、显示等都在这）
 → dtrace_postinit → loopattach → ether_family_init → cfil_init → pkt_mnglr_init → utun_register_control
```

### 79.3 这一版：在 `IOKitBSDInit` 之前复位

```
entry_probe_reset_after = "_IOKitBSDInit"
entry_probe_reset_in    = "_bsd_init"
entry_probe_reset_before = true
```

产物：`out/vendor_boot-chenfeng-ipad-pre-iokitbsd.img`，`7aedfd1b0af8f3e6…`

```bash
fastboot flash vendor_boot "E:\新建文件夹 (2)\out\vendor_boot-chenfeng-ipad-pre-iokitbsd.img"
fastboot boot "E:\新建文件夹 (2)\out\Mu-chenfeng-crumb2.img"
```

| 现象 | 结论 / 下一步 |
|---|---|
| 1–3 秒内复位 | 到了 `IOKitBSDInit` → 停住在它**内部或之后**（驱动匹配 / root device / launchd）→ 下一步看 IOKit 匹配了哪些驱动、卡在谁身上 |
| 一直停住 | 停住在 `proc_uuid_policy_init` 到 `IOKitBSDInit` 之间（网络初始化 `socketinit`/`domaininit`/`skywalk_init` 或 `kminit`）→ 下一步二分这一段 |
