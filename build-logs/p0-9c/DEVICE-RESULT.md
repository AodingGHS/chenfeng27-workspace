# P0-9C 真机结果（2026-12-15，已授权）

## 输入与写入

- 设备：Xiaomi Civi 4 Pro（`product=chenfeng`），唯一 fastboot 设备，`current-slot=a`，`is-userspace=no`，`partition-size:vendor_boot_a=0x6000000`。
- 候选 vendor_boot：`out/p09b-jk_wxey4/vendor_boot-chenfeng-p09b.img`，100,663,296 B，SHA-256 `d3d13fe632feccaa636abf757cf17bebfbd349319d6c1e36f48b4adafe7ebf66`。
- 临时引导 Mu：`out/Mu-chenfeng-p08-keys.img`，1,163,264 B，SHA-256 `fa1cea749bc8cd3ac772b47aac70d32587bd8be54f24ec9330c2a4706ba953a0`（60801）。
- `fastboot -s <serial> flash vendor_boot_a <candidate>`：`Sending 'vendor_boot_a' (98304 KB) OKAY`、`Writing 'vendor_boot_a' OKAY`，exit 0。
- `fastboot -s <serial> boot out/Mu-chenfeng-p08-keys.img`：`Sending 'boot.img' (1136 KB) OKAY`、`Booting OKAY`，exit 0。
- 设备命令与退出码日志：[device-20261215-111245.log](device-20261215-111245.log)。仅写入 `vendor_boot_a`；未改 B 槽、`misc`、`metadata`、`userdata`、`boot` 等分区，未自动重启。

## 屏幕观察（用户照片与口头确认）

1. 菜单前诊断页（60801）：
   - `CHENFENG P0-4 DIAG`、`BUILD 60801 G k=1`
   - `ENUM 0000000000000000 count=7`
   - `Self ? FAIL SFS 8000000000000003`（启动卷自身）
   - **`V1 R OK bytes=469`**（外部配置读取成功）
   - `V2`–`V6`、`V+` 为 `-`
   - `CHUNK 0 OK exp=1048576 act=1048576 dec=OK`
   - **`BLOCK IO OK last=196607`**（96 MiB、97,526 簇的候选 FAT32 可挂载）
   - `SCAN 1 RAM=seen`
   - `SELECT V1 APPLY OK`
   - `TOML OK 0000000000000000`
   - **`CONFIG SRC external apply=OK ent=1`**
   - 倒计时 `CONTINUE TO MENU IN 113 s - PRESS ANY KEY`
2. 按任意键进入菜单后按电源键启动，屏幕显示启动进度与日志：
   - `P8 08 DARWINBOOT`、`P8 09 VOLUME`、`P8 10 READ KERNEL`、`P8 11 PARSE KERNEL`、`P8 12 READ ADT`、`P8 13 READ TRUSTCACHE`
   - **`P8 14 VIDEO / MEMORY`**
   - **`P8 15 BEFORE MAP`**
   - `DARWINBOOT: ARM64 va=0xFFFFFFF007004000 pa=0x8c0004000 owned=0x10000000`
   - `DARWINBOOT: video base=0xE3940000 display=1 row=4944 width=1236 height=2750 depth=32`
   - `DARWINBOOT: command line: -v debug=0x14e cpus=1`
   - `DARWINBOOT: inputs validated; exiting boot services`
   - 背景仍为 CHENFENG 菜单（`version 0.1.0`、`config: \EFI\UniXNU\unixnu.toml`、启动项 `Boot kernel.macho (cpu...)`）；底部可见 `07 CALL LOADER` 及 `ExitBootServicesHandler, Status = 0x0`。
3. 之后屏幕保持静止；用户确认 **左上角出现品红色方块、右下角出现绿色小方块**。按 DarwinBoot 代码，品红块由 `DarwinBreadcrumb` 在 `ExitBootServices` 成功后绘制，绿色小方块由 `DarwinEnter` 在关闭 MMU/cache 并 `br x1` 跳转内核前绘制。
4. 之后未再出现文字变化、panic 或自动重启；主机侧 `fastboot devices` / `adb devices` 均为空。

## 结论

- P0-9B 候选镜像在真机上成功挂载 FAT32、读取 469 B 外部配置并应用唯一启动项。
- 60801 + 候选通过了 13 → **14 VIDEO / MEMORY** → **15 BEFORE MAP**，打印 `inputs validated; exiting boot services`，并完成 `ExitBootServices`、品红/绿色标记绘制和向内核入口的跳转（绿色小方块确认）。
- 未观察到 XNU `-v` 控制台输出或 panic 文本；进入内核后的执行情况没有直接证据，设备停留在静止屏幕（可能已在内核早期挂起/异常且视频控制台未输出）。**不声称 XNU 已成功启动。**
- 进入内核前打印的 `pa=0x8c0004000`、`owned=0x10000000` 与 P0-9B.1 示例假设一致（`[0x8c0004000, 0x8d0004000)`）。

## 设备当前状态与回退

- 测试结束后设备停留在静止画面；用户手动长按电源+音量下进入 bootloader fastboot，并选择 `--target stock` 恢复原厂。
- 回退预览（退出码 0，未调用 fastboot）确认目标为 `C:\cf\restore\vendor_boot-stock.img`，100,663,296 B，SHA-256 `0bf4a80a28ee09168bcc5b99d56c07d0372dd6e2a1167b55f88a4950acecfdab`。
- `scripts/rollback-vendor-boot.py --target stock --serial <serial> --commit --log build-logs/p0-9c/rollback-stock-20261215-111821.log`（Windows Python 3.12）实际执行：
  - `fastboot devices`：唯一设备 `serial` 与显式序列号一致；
  - `getvar product = chenfeng`、`getvar current-slot = a`、`getvar is-userspace = no`、`partition-size:vendor_boot_a = 0x6000000` 全部符合；
  - `fastboot -s <serial> flash vendor_boot_a C:\cf\restore\vendor_boot-stock.img`：`Sending 'vendor_boot_a' (98304 KB) OKAY`、`Writing 'vendor_boot_a' OKAY`，退出码 0；
  - 完整输出与退出码保存于 [rollback-stock-20261215-111821.log](rollback-stock-20261215-111821.log)。
- 仅写入 `vendor_boot_a`（stock）；未写入 B 槽、`misc`、`metadata`、`userdata`、`boot` 等分区；工具不自动重启。
- 回退后按用户要求执行 `fastboot -s <serial> reboot`：`Rebooting OKAY`，退出码 0；用户确认手机已正常重启恢复（日志同 `rollback-stock-20261215-111821.log`）。
