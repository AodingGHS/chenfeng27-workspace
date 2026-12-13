## 86. 挂了 panic 补丁却仍无文字：说明没走到失败分支（2026-12-11 02:04）

### 86.1 现象

`mountpanic` 版（失败改 `panic("chenfeng: cannot mount root, errno = %d")` + IOBSD 等待 30 s→1 s）实机：**没有 panic 文字，仍彩条**。

结论：内核**没有走到** `vfs_mountroot()` 返回失败的那个分支。可能的位置只剩两个：

1. 卡在 `setconf()` → `IOFindBSDRoot()` 里面（即便等待已缩到 1 秒）；
2. 卡在 `vfs_mountroot()` **内部**（mount 尝试里），此时既不会返回也不会 panic。

### 86.2 这一版：用当前内核再探 `vfs_mountroot` 调用点

payload 里放「`vfs_mountroot` 调用点前复位」，内核就是 `mountpanic` 那版（含 1 秒等待）：

产物：`out/vendor_boot-chenfeng-ipad-pre-mountroot2.img`，`9a94dbef5b3bee64…`

```bash
fastboot flash vendor_boot "E:\新建文件夹 (2)\out\vendor_boot-chenfeng-ipad-pre-mountroot2.img"
fastboot boot "E:\新建文件夹 (2)\out\Mu-chenfeng-crumb2.img"
```

| 现象 | 结论 / 下一步 |
|---|---|
| 1–3 秒内复位 | 走到了 `vfs_mountroot()` 的调用点 ⇒ **卡在它内部**（APFS 挂载尝试里等锁/等块设备）→ 下一步看 `vfs_mountroot`/APFS 的 `mount` 路径 |
| 一直停住 | 卡在 `setconf()`/`IOFindBSDRoot()` 里 ⇒ 下一步探 `_IOFindBSDRoot` 调用点前，并可把 `IOFindBSDRoot` 里 `waitForMatchingService` 之后的 `IOSleep(5 s)`/匹配循环一起改短 |
