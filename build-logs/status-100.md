## 100. UFS 三级诊断镜像（2026-12-11 03:31）

UFS 驱动已进内核（§98），provider 限制放开到 `IOPlatformDevice`（§99），现在按驱动的内建探针出三级镜像：

| 级别 | 镜像 | sha256 | 启动参数 | 预期输出 |
|---|---|---|---|---|
| 1 | `vendor_boot-chenfeng-ipad-ufsprobe10.img` | `cd09928e8b6fd5c3…` | `native-ufs-probe=10` | `hostBringUp()` + userdata GPT + 首块，panic 打印 |
| 2 | `vendor_boot-chenfeng-ipad-ufsprobe11.img` | `219bdda86164b7e0…` | `native-ufs-probe=11` | 根窗口列表 + 每个窗口的 GPT 签名与 sha256 |
| 3 | `vendor_boot-chenfeng-ipad-ufsroot1.img` | `51ff3b62e57af086…` | `pmgr=2 native-ufs-root=1` | 真正的根发布路径（`startRoot`）|

（3 需要 `pmgr=2`：源存储的 PMGR 桥，否则 AMFI 会 `No PMGR`。）

### 判读顺序

1. 先刷 **level 1**：出现 `NATIVE_UFS root check` 及其数值 = 控制器 + LUN0 + userdata GPT 全部可用；
2. 若 1 成功，刷 **level 2**：能看到根窗口（`w0/w1` 的 offset/size/sha）说明 manifest 与窗口解析都对；
3. 最后刷 **level 3**：`native-ufs-root=1` 会尝试发布根卷；因为我们的 verified-root key 还是占位符，预期会被拒（不发布）或 panic 说明原因——那就是下一步要补的「17.7.11 签名策略」。

```bash
# 每次都是：先 flash vendor_boot，再 fastboot boot crumb2
fastboot flash vendor_boot "E:\新建文件夹 (2)\out\vendor_boot-chenfeng-ipad-ufsprobe10.img"
fastboot boot "E:\新建文件夹 (2)\out\Mu-chenfeng-crumb2.img"
```
