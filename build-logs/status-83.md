## 83. A/B：跳过 `inittodr(0)`，复位点放在 `vfs_mountroot` 前（2026-12-11 01:50）

### 83.1 已知

- `pre-inittodr`（`inittodr` 前）→ 1–3 秒复位 ⇒ 走到了 `inittodr` 的调用点；
- `pre-mountroot`（`vfs_mountroot` 前，`inittodr` 正常执行）→ **停住**。

`inittodr()` 本身只做 `microtime(&tv)` + 一个负值检查，真正的硬件访问在 `microtime()` 取的「日历」里（平台时钟 / RTC）。

### 83.2 这一版

1. 注释掉 `bsd_init.c` 的 `inittodr(0);`（保留注释说明）；
2. 复位点仍放在 `vfs_mountroot` 之前。

产物：`out/vendor_boot-chenfeng-ipad-nodr.img`，`c98d3b08f015fc59…`
内核：pass1 `4decc5aa8f02e16a…`，pass2 `f25b4b58e9…`

```bash
fastboot flash vendor_boot "E:\新建文件夹 (2)\out\vendor_boot-chenfeng-ipad-nodr.img"
fastboot boot "E:\新建文件夹 (2)\out\Mu-chenfeng-crumb2.img"
```

| 现象 | 结论 |
|---|---|
| 1–3 秒内复位 | 跳过 `inittodr` 就走到根挂载了 ⇒ **就是 RTC/日历读取卡死** → 下一步改 `PE_get_datetime`（`ArmDTPlatform` 的 RTC 读）加超时或返回固定值 |
| 一直停住 | 与 `inittodr` 无关 ⇒ 卡在 `setconf()` 或 `vfs_mountroot()` 本身 → 下一步查存储栈（APFS 找根卷）|
