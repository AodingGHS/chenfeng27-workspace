### 67.5 真机结果：只有品红 → arming 卡死，先做 dry-run（2026-12-11 00:15）

刷写 misc 版（`31b49122…`）后**屏上只有品红**，连内核入口的蓝带（stage-1 cave）都没有 → 说明 `DarwinEnter(...)` 根本没有执行，卡在它前面的 `DarwinArmFastboot()` 里；最可能是 **Qualcomm `UFSDxe` 的 `WriteBlocks` 阻塞**（读没问题，写可能一直不返回）。

改法：把写操作放到编译开关后面，先只做「定位 + 打印」：

```c
#ifndef DARWIN_FASTBOOT_WRITE
#define DARWIN_FASTBOOT_WRITE 0   // 0: 只定位并报告；1: 真的写 bootonce-bootloader
#endif
```

并在函数里加了三处进度打印：

```
DARWINBOOT: fastboot arm: looking for misc
DARWINBOOT: fastboot arm: <N> partition(s)
DARWINBOOT: misc found, <X> blocks of <Y> bytes, write=0
```

产物：`out/Mu-chenfeng-armdry.img`，`6059983d008ffc53…`（1,155,072 B）。

**判读**：

| 屏上 | 结论 |
|---|---|
| 三行打印都在，后面照常出现绿/黄/红 | 枚举和定位都没问题，**卡点是写** → 下一步换 `EFI_DISK_IO_PROTOCOL` 写或改用 512 字节对齐写，再不行就放弃 loader 侧写入 |
| 停在 `looking for misc` | `LocateHandleBuffer` 就卡住了（可能性低）|
| 一行都没有、只有品红 | `DarwinArmFastboot()` 入口就出事（比如 Print 本身）|
| 打印完但仍无绿/黄/红 | 说明不是 arming 的问题，是 resto 的 `DarwinEnter` 参数/顺序有误，回查源码 |
