# 单槽 `vendor_boot_a` 回退方案与离线模拟 · 2026-12-15

只读离线设计与模拟：**未连接或操作手机，未执行真实 fastboot/adb，未改写任何镜像或脚本部署副本**。P0-9C 仍暂停，需用户重新明确授权。

## 1. 工具

`scripts/rollback-vendor-boot.py`（`2c412d39…`）。默认仅离线预览，**不加 `--commit` 不调用 fastboot**。

```bash
# 预览（只验证本地参数/镜像并打印计划，不接触设备）
python3 scripts/rollback-vendor-boot.py --target pre-experiment --serial <设备的fastboot序列号>
python3 scripts/rollback-vendor-boot.py --target stock --serial <设备的fastboot序列号>

# 真正执行唯一一次写入（仅在用户单独授权后使用）
python3 scripts/rollback-vendor-boot.py --target pre-experiment --serial <序列号> --commit --log rollback.log
```

可选 `--image PATH` 仍要求内容完全匹配所选目标的固定 SHA-256；`--fastboot PATH` 指定 fastboot；`--timeout` 每条命令超时（默认 120 秒）。

### 两个显式目标（区分“回到实验前状态”与“恢复原厂”）

| `--target` | 含义 | 来源与完整摘要 |
|---|---|---|
| `pre-experiment` | 回到 P0-9C 实验前 A 槽的最后已知内容（P0-7 A 槽测试镜像，不是原厂） | `out/vendor_boot-chenfeng-p07-fat96.img`，100,663,296 B，`2cb62ec6708dbcdafeb48e287eff9cd077ee3ed8e7db27d4427f82eee983db11`；来源 `build-logs/p0-7/device-20261214-091642.log:17` 与 `build-logs/p0-7/manifest.json` |
| `stock` | 恢复原厂 vendor_boot | `C:\cf\restore\vendor_boot-stock.img`（工作区 `out/restore/vendor_boot-stock.img` 同图），100,663,296 B，`0bf4a80a28ee09168bcc5b99d56c07d0372dd6e2a1167b55f88a4950acecfdab` |

> 设备当前槽位与实际 `vendor_boot_a` 内容未知（本轮未查询）。`pre-experiment` 是历史记录中最后一次对 `vendor_boot_a` 的写入；它是测试镜像而不是原厂镜像。执行前仍须核对设备与槽位；本工具不尝试自动判断当前分区内容。

## 2. 安全约束（代码与模拟共同验证）

- 默认无动作：无 `--commit` 时零 fastboot 调用；`--slot b` 直接以退出码 2 拒绝。
- 只允许 `vendor_boot_a`（slot a）；代码中没有 B 槽、`misc`、`metadata`、`userdata`、`erase`、`-w`、`reboot`、临时 `boot` 等任何调用路径。
- `--commit` 时先本地校验镜像：存在、大小 100,663,296 B、`VNDRBOOT` v4 魔数、完整 SHA-256 与目标固定值一致；不匹配退出 3 且不发任何设备命令。
- 设备预检顺序（每步失败立即停止，不写）：唯一 fastboot 设备且序列号等于 `--serial` → `product == chenfeng` → `current-slot == a` → `is-userspace == no`（bootloader fastboot，非 fastbootd） → `partition-size:vendor_boot_a == 0x6000000`。
- 唯一写命令：`fastboot -s <serial> flash vendor_boot_a <image>`；返回码必须为 0，且输出必须包含 `Writing 'vendor_boot_a' ... OKAY`，否则按失败停止。
- 不重启、不临时引导、不等待 Android 启动；完整输出与退出码可通过 `--log` 保存。

退出码：`0` 成功/预览；`2` 参数（含 slot b）；`3` 本地镜像不符；`4` 设备选择（零/多设备/序列号不符）；`5` 机型/状态/分区大小不符；`6` 槽位不符；`7` fastboot 命令失败或未确认 OKAY；`8` 超时。

## 3. 离线模拟（假 fastboot）

`diagnostics/p09b/rollback_sim.py`（`f9152dd9…`）使用临时假 fastboot 记录每次参数并返回脚本化结果。结果：`out/p09b-rollback-4sd_nawb/report.json`（`e2b84820…`），**22/22 用例通过**（2 个预览零设备命令、2 个成功写路径、18 个拒绝路径），所有调用参数检查无禁止命令。

| 类别 | 用例 | 结果 |
|---|---|---|
| 预览（零 fastboot 调用） | `preview_pre_experiment`、`preview_stock` | rc=0，调用列表 `[]`，输出完整目标 SHA-256 |
| 参数/本地镜像 | `slot_b_rejected` (2)、`image_missing`/`image_wrong_size`/`image_bad_magic`/`image_wrong_hash`/`image_wrong_target` (3) | 全部在设备命令前停止 |
| 设备选择 | `zero_devices`、`multiple_devices`、`wrong_serial` (4)；`devices_timeout` (8) | 仅调用 `fastboot devices`，无 getvar/flash |
| 机型/状态/槽位 | `product_mismatch` (5)、`slot_mismatch` (6)、`userspace_fastbootd` (5)、`partition_size_mismatch` (5) | 停在对应 getvar，之后零写入 |
| 命令失败/超时 | `getvar_command_failure` (7)、`getvar_timeout` (8)、`flash_failure` (7)、`flash_missing_okay` (7) | getvar 失败零 flash；flash 失败仅有一次写入尝试且无后续命令 |
| 成功写路径 | `success_pre_experiment`、`success_stock` (0) | 调用严格为 `devices` → 4 个 `getvar` → `flash vendor_boot_a <对应镜像>`；每个恰好一次 flash；`--log` 保存完整输出/退出码 |

## 4. 与旧恢复脚本的边界

- 未修改也未使用 `C:\cf\restore\restore-android.ps1`、`out/restore/restore-android.ps1` 或仓库旧 `scripts/restore-android.ps1`（后者仍是双槽+misc 恢复，不适用于单槽回退）。
- 新工具不处理 `misc`/`metadata`/`userdata`/B 槽；如果设备因其他原因需要完整恢复，应另行评估，不在本方案范围。

## 5. 未证明 / 限制

- 全部验证基于假 fastboot；未测试真实 fastboot 34.0.5 的 stderr/stdout 细节、USB 断连、写入中断、设备端 AVB/槽位状态或实际回滚结果。
- 未执行任何真机内存/内核实验；P0-9C 的候选镜像 `d3d13fe6…` 仍未上机验证。
- 下一步：等待用户重新授权后才可现场核对设备序列号、`product`、`current-slot`、分区大小与现有 `vendor_boot_a` 内容，再决定是否使用 `--commit`；在此之前只做离线准备。
