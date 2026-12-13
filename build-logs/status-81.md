## 81. 卡在 `IOKitBSDInit` 与 `vfs_mountroot` 之间：二分网络初始化（2026-12-11 01:45）

### 81.1 已知

- `pre-iokitbsd`（`IOKitBSDInit` 前）→ 1–3 秒复位 ⇒ 到了 `IOKitBSDInit`；
- `pre-mountroot`（`vfs_mountroot` 前）→ **一直停住** ⇒ 没到根挂载。

⇒ 停住点在 `IOKitBSDInit()` 与 `vfs_mountroot()` 之间，即 `bsd_init` 里这一串网络初始化：

```
IOKitBSDInit()                     ← 已到
dtrace_postinit()
loopattach()
ether_family_init()
cfil_init()
pkt_mnglr_init()
utun_register_control()
…（netboot 判定等）
vfs_mountroot()                    ← 未到
```

### 81.2 这一版：在 `ether_family_init` 之前复位

产物：`out/vendor_boot-chenfeng-ipad-pre-ether.img`，`a4cae466c897eda9…`

```bash
fastboot flash vendor_boot "E:\新建文件夹 (2)\out\vendor_boot-chenfeng-ipad-pre-ether.img"
fastboot boot "E:\新建文件夹 (2)\out\Mu-chenfeng-crumb2.img"
```

| 现象 | 结论 / 下一步 |
|---|---|
| 1–3 秒内复位 | `dtrace_postinit` + `loopattach` 都过了 → 停住在 `ether_family_init` / `cfil_init` / `pkt_mnglr_init` / `utun_register_control` 或 `bsd_init` 尾段 → 继续往后切 |
| 一直停住 | 停住在 `dtrace_postinit` 或 **`loopattach`**（loopback 接口 attach，要 mbuf/ifnet 就绪）→ 下一步探 `_loopattach` 前 |
