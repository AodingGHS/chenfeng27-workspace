### 67.6 根因：arming 被放在 `ExitBootServices` 之后（2026-12-11 00:21）

「只有品红」的真正原因不是 UFS 写，而是**调用位置错了**：

```c
Status = gBS->ExitBootServices (mImage, Key);
if (!EFI_ERROR (Status)) {
  ...
  DarwinBreadcrumb (...);   // 只是写帧缓冲，不需要 Boot Services → 正常
  DarwinArmFastboot ();     // ← 这里 Boot Services 已经没了
  DarwinEnter (...);
```

`ExitBootServices` 之后 `gBS->LocateHandleBuffer`、`HandleProtocol`、`AllocatePool`、`Print` **全部失效**，调用它们的结果就是卡死 —— 而且 `Print` 也没了，所以屏上一个字都不出、只剩品红。UFS 写本身还没被验证过。

改法：把 arming 挪到 `ExitBootServices` **之前**，并且只在第一次尝试时做一次：

```c
    if (Attempt == 0) {
      DarwinArmFastboot ();
    }
    Status = gBS->ExitBootServices (mImage, Key);
```

产物（写操作仍关闭，`DARWIN_FASTBOOT_WRITE 0`，只定位并打印）：
`out/Mu-chenfeng-miscprobe.img`，`0ff6d153627155c3…`（1,155,072 B）。

刷法（先 flash 后 boot）：

```bash
fastboot flash vendor_boot "E:\新建文件夹 (2)\out\vendor_boot-chenfeng-ipad-cpufull.img"
fastboot boot "E:\新建文件夹 (2)\out\Mu-chenfeng-miscprobe.img"
```

预期：`inputs validated` 之后、跳内核之前，出现

```
DARWINBOOT: fastboot arm: looking for misc
DARWINBOOT: fastboot arm: <N> partition(s)
DARWINBOOT: misc found, <X> blocks of <Y> bytes, write=0
```

然后照常跳内核（绿/黄/红）。三行都在 → 定位没问题，把开关改 1 就能真正 arm；如果 `misc found` 不出现，说明分区名不叫 `misc`（下一轮打印前几个分区名看看）。
