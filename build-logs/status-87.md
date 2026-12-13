## 87. 结论：卡在「没有根设备」，内核在 `while (!service)` 里等 IOMedia（2026-12-11 02:20）

### 87.1 死等的地方

`iokit/bsddev/IOKitBSDInit.cpp` 的 `IOFindBSDRoot()` 尾部：

```c
do {
	t.tv_sec = ROOTDEVICETIMEOUT;
	service = IOService::waitForService(matching, &t);
	if ((!service) || (mountAttempts == 10)) {
#if !XNU_TARGET_OS_OSX || !defined(__arm64__)
		PE_display_icon(0, "noroot");
		IOLog("Still waiting for root device\n");
#endif
		...
#if XNU_TARGET_OS_OSX && defined(__arm64__)
		// The disk isn't found - have the user pick from System Recovery.
		(void)IOSetRecoveryBoot(BSD_BOOTFAIL_MEDIA_MISSING, NULL, true);
#elif XNU_TARGET_OS_IOS
		panic("Failed to mount root device");
#endif
	}
} while (!service);
```

- 我们的构建是 **macOS arm64**（`XNU_TARGET_OS_OSX && __arm64__`），所以走的不是 `panic("Failed to mount root device")`，而是 `IOSetRecoveryBoot(...)` —— 去画 icon / 走恢复模式，**屏幕上什么都不显示**，看起来就完全像死机。
- 循环本身 `while (!service)` 是**无限等待**：只要没有任何 `IOMedia` 匹配根设备，就永远不返回。

这解释了为什么：
- `inittodr` 排除、`IOFindBSDRoot` 前的探针能复位、`vfs_mountroot` 前的探针永远不复位；
- 打了「挂根失败 → panic」补丁也不出字（根本走不到 `vfs_mountroot()` 的返回值）。

### 87.2 结论

> 内核已经走到根挂载这一步，但它**找不到任何可挂载的根设备**：没有存储驱动发布 `IOMedia`。

### 87.3 这一版：把「没有根设备」喊出来

`IOFindBSDRoot()` 的 macOS arm64 分支改成：

```c
panic("chenfeng: no root device (waited %d times, no IOMedia matched)", mountAttempts);
```

并把重试之间的 `IOSleep(5 s)` 去掉，失败立刻可见。

产物：`out/vendor_boot-chenfeng-ipad-noroot.img`

```bash
fastboot flash vendor_boot "E:\新建文件夹 (2)\out\vendor_boot-chenfeng-ipad-noroot.img"
fastboot boot "E:\新建文件夹 (2)\out\Mu-chenfeng-crumb2.img"
```

### 87.4 下一步的存储方案（三选一）

| 方案 | 现状 | 工作量 |
|---|---|---|
| **`RamBlock` + 文件系统镜像** | 驱动已在本地（从 ADT `/chosen/memory-map` 的 `RAMDisk`/`PackedRAMDisk` 取介质）；缺一个能在 Linux 上做的镜像（HFS+ 可用 `mkfs.hfsplus`）和用户态（launchd/dyld 不在这台机器）| 中：镜像 + 把镜像放进 `/chosen/memory-map` |
| **UFS 驱动**（真机存储）| 本工作区没有 `ShengUfs`/`NativeUfs` 分叉，需要先引进来 | 大 |
| `VirtioMmioBlock` | 需要 virtio 设备，真机没有 | 不适用 |

现实推荐：**先 `RamBlock` + 最小 HFS+ 镜像**把「挂上根卷 → 执行第一个程序」这条路打通（这是从内核到用户态的最后一步），再回头做 UFS。
