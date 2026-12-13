### 67.8 ABL 不认：先做回读验证（2026-12-11 00:34）

真机结果：**四行日志都在**（`misc armed bootonce-bootloader; resets land in fastboot`），10 秒复位后仍然回到 **ABL 菜单**而不是 fastboot。

两种可能：

1. 写虽然返回 `EFI_SUCCESS`，但**没有真正落盘**（UFS 写缓存/写保护），ABL 读到的还是空的；
2. 写真的落盘了，但**这个 ABL 不认 `bootonce-bootloader`**（或它读的位置不是分区偏移 0）。

所以在写入后加了一次**回读 + 打印**，并且顺手把 A/B 布局的两个副本位置（偏移 4096 / 6144）也写上：

```c
for (Lba = 0; Lba < 3; Lba++) {
  UINT64 Offset = (Lba == 0) ? 0 : ((Lba == 1) ? 4096 : 6144);
  ...WriteBlocks(Block, ...); FlushBlocks; ReadBlocks(Block, ...);
  Print (L"DARWINBOOT: misc @%lu (lba %lu) = %a [%r]\n", Offset, Block, (CHAR8 *)Sector, Status);
  if (Lba == 0) {
    Print (L"DARWINBOOT: misc %s bootonce-bootloader; resets land in fastboot\n", ...);
  }
}
```

产物：`out/Mu-chenfeng-fastboot.img`，`ab5921f8ff996c8d…`。

预期日志（512 字节扇区时是 lba 0 / 8 / 12）：

```
DARWINBOOT: misc @0 (lba 0) = bootonce-bootloader [Success]
DARWINBOOT: misc armed bootonce-bootloader; resets land in fastboot
DARWINBOOT: misc @4096 (lba 8) = bootonce-bootloader [Success]
DARWINBOOT: misc @6144 (lba 12) = bootonce-bootloader [Success]
```

| 回读显示 | 结论 / 下一步 |
|---|---|
| 三处都是 `= bootonce-bootloader` | 写是**真的落盘**了，ABL 不认这个命令/位置 → 换 `boot-fastboot` 或写 `slot_suffix`，或改走别的机制 |
| 显示 `=  [Success]`（等号后面空） | 写没落盘（缓存/写保护）→ 换 `EFI_DISK_IO_PROTOCOL` 或对**整盘**（非分区）写 |
| 某处 `unreadable` | 该 LBA 不可读，分区比预期小，只保留偏移 0 |
