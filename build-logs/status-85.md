## 85. 把「挂不上根」变成可见 panic（带 errno）（2026-12-11 02:01）

### 85.1 为什么等 90 秒也没变化

`bsd_init()` 的根挂载是个**无限重试循环**：

```c
while (TRUE) {
	setconf();                      /* IOFindBSDRoot：等 IOBSD 匹配最长 30 s */
	if (0 == (err = vfs_mountroot())) { break; }
	rootdevice[0] = '\0';
	printf("cannot mount root, errno = %d\n", err);   /* ← 我们看不到这行 */
}
```

失败就无限重试，每次再等最多 30 秒（`IOFindBSDRoot` 里的 `waitForMatchingService(…, 30 s)`），所以表现就是「永远彩条」。而失败原因只打到 `printf`（内核控制台），我们看不到。

### 85.2 这一版

1. `bsd_init.c`：把 `printf("cannot mount root, errno = %d\n", err)` 换成
   `panic("chenfeng: cannot mount root, errno = %d", err)` —— 让 **errno 直接打到 panic 屏**；
2. `IOKitBSDInit.cpp`：`waitForMatchingService` 的 30 秒缩到 **1 秒**，每轮重试不再卡半分钟。

产物：`out/vendor_boot-chenfeng-ipad-mountpanic.img`，`2ab54165dabaaf5a…`
内核：pass1 `a5b2234c472a18fe…`，pass2 `67f2329e2a15ba25…`

```bash
fastboot flash vendor_boot "E:\新建文件夹 (2)\out\vendor_boot-chenfeng-ipad-mountpanic.img"
fastboot boot "E:\新建文件夹 (2)\out\Mu-chenfeng-crumb2.img"
```

### 85.3 判读（errno）

| errno | 含义 | 下一步 |
|---|---|---|
| 6 (`ENXIO`) | 没有可用的根设备（没有块设备驱动 bind 上）| 存储栈：需要块设备（本地驱动里有 `RamBlock`，或 UFS 驱动）|
| 19 (`ENODEV`) | 同上，设备不存在 | 同上 |
| 5 (`EIO`) | 设备在但读失败 | 查该块驱动 |
| 2 (`ENOENT`) | 找得到设备但文件系统不认 | APFS 匹配 |
| 22 (`EINVAL`) | 参数/镜像不对 | 查 rootdevice/rd |

（预测：大概率是 6/19 —— 这台机器的内核里还没有可用的 `vendor_boot`/UFS 块设备提供根卷。）
