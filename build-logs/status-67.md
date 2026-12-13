## 67. DarwinBoot 写 misc：以后复位直接落 fastboot（2026-12-11 00:1x）

### 67.1 做法

`~/UniXNU/drivers/DarwinBoot/DarwinBootPkg/Driver/DarwinBoot.c` 新增 `DarwinArmFastboot()`：

1. `LocateHandleBuffer(ByProtocol, &gEfiPartitionInfoProtocolGuid)` 拿到所有 GPT 分区句柄（平台 `Include/DXE.inc` 里本来就有 `PartitionDxe`）；
2. 用 `EFI_PARTITION_INFO_PROTOCOL.Info.Gpt.PartitionName` 挑出 `misc`；
3. 取它的 `EFI_BLOCK_IO_PROTOCOL`，把第 0 个扇区清空后写入 32 字节的 Android bootloader message：
   `command = "bootonce-bootloader"`，然后 `FlushBlocks`；
4. 在两处 `DarwinBreadcrumb(...)` 之后、`DarwinEnter(...)` 之前调用它。

效果：之后**任何复位**（探针的 SMC 复位、真 fault 复位、看门狗）再起来时，ABL 看到 misc 里的 `bootonce-bootloader` 就直接进 fastboot，不用再点菜单。命令是一次性的，ABL 消费后会清掉；本 loader 每次启动都会重新写入。

屏上会多一行确认：

```
DARWINBOOT: misc armed bootonce-bootloader; resets land in fastboot
```

（若 UFS 驱动的 `WriteBlocks` 被拒，会打印 `refused`；找不到 misc 会打印 `not writable` 或 `no partition info protocol` —— 这些都不影响正常启动。）

### 67.2 差点踩的坑：DarwinBoot 源码还停在 NOJUMP 状态

第 57 节做「不跳转对照实验」时，把两处

```c
DarwinEnter (ArgsAddress, Address + Kernel.Entry - Kernel.Base, Address, HeadSize, Video[0], Video[2] * Video[4]);
```

换成了

```c
/* DARWINBOOT_NOJUMP: hold here instead of jumping */
CpuDeadLoop ();
```

**这个改动一直留在工作树里**（22:47 的 `Mu-chenfeng-crumb.img` 是在它之前编的，所以能跳）。这次改 misc 时如果直接 `build_uefi.py`，编出来就是 NOJUMP 固件 —— 设备会停在品红块、永远不进内核，还会被误判成「内核没跑」。

已恢复两处 `DarwinEnter(...)`，同时保留面包屑和 misc 写入，现在的三个顺序是：

```c
DarwinBreadcrumb (Video[0], Video[2], Video[5]);   // 品红
DarwinArmFastboot ();                              // 写 misc
DarwinEnter (...);                                 // 跳内核
```

**以后编 UEFI 前先看 `git -C ~/UniXNU/drivers/DarwinBoot diff`，确认没有 NOJUMP 残留。**
