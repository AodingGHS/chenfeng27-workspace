## 84. 「停住」的真相可能是 `IOFindBSDRoot()` 的 30 秒等待（2026-12-11 01:54）

### 84.1 关键发现

`iokit/bsddev/IOKitBSDInit.cpp` 的 `IOFindBSDRoot()`：

```c
// stall here for anyone matching on the IOBSD resource to finish (filesystems)
matching = IOService::serviceMatching(gIOResourcesKey);
matching->setObject(gIOResourceMatchedKey, gIOBSDKey);
if ((service = IOService::waitForMatchingService(matching, 30ULL * kSecondScale))) {
	OSSafeReleaseNULL(service);
} else {
	IOLog("!BSD\n");
}
...
if (mountAttempts++) {
	IOLog("mount(%d) failed\n", mountAttempts);
	IOSleep(5 * 1000);
}
```

- 它要**等一个有文件系统匹配 `IOBSD` 资源**的服务，**最长 30 秒**；
- 等不到就打 `!BSD` 然后继续；
- 若 `vfs_mountroot()` 失败，`bsd_init` 会重试（每次再 `IOSleep(5 s)`）。

所以之前在 `vfs_mountroot` 前探针「一直停住」，很可能只是**这 30 秒的等待**（我们每次观察都不到 30 秒），而不是死锁。

### 84.2 这一版：纯净 payload + 让设备多等

零值 ADT + `cpus=1` + panic 屏，**没有探针**（`inittodr` 仍是跳过的）：

产物：`out/vendor_boot-chenfeng-ipad-wait.img`，`dc073e340b364871…`

```bash
fastboot flash vendor_boot "E:\新建文件夹 (2)\out\vendor_boot-chenfeng-ipad-wait.img"
fastboot boot "E:\新建文件夹 (2)\out\Mu-chenfeng-crumb2.img"
```

**刷完彩条出现后请至少等 60–90 秒**（30 秒 IOBSD 等待 + 可能的 5 秒重试 + APFS 启动时间），观察：

| 现象（等满 90 秒后） | 结论 / 下一步 |
|---|---|
| 出现新的 panic 文字 | 越过了根挂载 → 按文案继续 |
| 屏幕有变化（进度条/白屏/Apple logo 之类）| 根卷挂上了 → 用户态方向 |
| 一直彩条不变 | 卡在 `IOFindBSDRoot` 之后（`vfs_mountroot` 找不到根卷，或在重试循环里）→ 下一步把 `IOFindBSDRoot` 的超时改短（30 s → 1 s），并把 `mountAttempts` 重试限制住，好让失败快速暴露 |
