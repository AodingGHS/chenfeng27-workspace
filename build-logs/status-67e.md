### 67.7 定位通过 → 打开写入（2026-12-11 00:24）

真机结果：三行打印都在、色块全回来了 → `LocateHandleBuffer`、`PartitionInfo` 枚举、`misc` 匹配都正常，`ExitBootServices` 之前的调用位置也对了。

于是把开关打开：

```c
#define DARWIN_FASTBOOT_WRITE 1
```

产物：`out/Mu-chenfeng-fastboot.img`，`75d1aec5dce2c229…`（1,155,072 B）。

刷法（先 flash 后 boot）：

```bash
fastboot flash vendor_boot "E:\新建文件夹 (2)\out\vendor_boot-chenfeng-ipad-cpufull.img"
fastboot boot "E:\新建文件夹 (2)\out\Mu-chenfeng-fastboot.img"
```

**预期日志**（`inputs validated; exiting boot services` 之前）：

```
DARWINBOOT: fastboot arm: looking for misc
DARWINBOOT: fastboot arm: <N> partition(s)
DARWINBOOT: misc found, <X> blocks of <Y> bytes, write=1
DARWINBOOT: misc armed bootonce-bootloader; resets land in fastboot
```

之后内核照常跑（绿/黄/红），探针 10 秒复位 → **设备应直接进 fastboot**，`fastboot devices` 能看到。

**判读**：

| 现象 | 结论 / 下一步 |
|---|---|
| 第四行是 `armed`，复位后进 fastboot | 成功。以后流程固定为「flash vendor_boot → fastboot boot」循环，不再点菜单 |
| 第四行是 `refused` | UFS 驱动的 `WriteBlocks` 返回错误 → 换 `EFI_DISK_IO_PROTOCOL` 写（下一版）|
| 停在 `misc found … write=1` 之后、不跳内核 | 写阻塞（UFS 写不支持）→ 放弃 loader 侧写入，改回 `WRITE 0`，另想办法 |
| 复位后仍是 ABL 菜单 | 写成功了但 ABL 不认这个命令名 → 试 `boot-fastboot` / `fastboot` 等变体 |
