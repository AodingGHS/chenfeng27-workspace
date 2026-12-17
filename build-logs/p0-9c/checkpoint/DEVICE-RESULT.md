# P0-9C 后续诊断内核真机结果（2026-12-15，已授权）

## 1. 输入与执行

- 设备：`5a3e2d70`（唯一 fastboot 设备），`product=chenfeng`、`current-slot=a`、`is-userspace=no`、`partition-size:vendor_boot_a=0x6000000`，与授权前约束一致。
- 诊断候选：`out/p09c-fr43eweq/vendor_boot-chenfeng-p09c-checkpoint.img`（100,663,296 B，SHA-256 `ff7bf9c5cb9eef304fd028b1bd9de04afbf4122ea9bb00b0d319103ffdf56836`）。
- 临时引导 Mu：`out/Mu-chenfeng-p08-keys.img`（1,163,264 B，SHA-256 `fa1cea749bc8cd3ac772b47aac70d32587bd8be54f24ec9330c2a4706ba953a0`，60801）。
- 执行记录：`build-logs/p0-9c/device-checkpoint-20261215-115409.log`
  - `fastboot -s 5a3e2d70 flash vendor_boot_a <候选>`：`Sending 'vendor_boot_a' (98304 KB) OKAY`、`Writing 'vendor_boot_a' OKAY`，退出码 0；只写入 `vendor_boot_a`。
  - `fastboot -s 5a3e2d70 boot out/Mu-chenfeng-p08-keys.img`：`Sending 'boot.img' (1136 KB) OKAY`、`Booting OKAY`，退出码 0。

## 2. 屏幕观测（用户照片与口述确认）

1. 60801 诊断页：`CHENFENG P0-4 DIAG`、`BUILD 60801 G k=1`、`V1 R OK bytes=469`、`CHUNK 0 OK exp=1048576 act=1048576 dec=OK`、`BLOCK IO OK last=196607`、`CONFIG SRC external apply=OK ent=1`；与上一轮一致。
2. 进入菜单后按电源键启动内核，屏幕显示：
   - `P8 08 DARWINBOOT`、`P8 09 VOLUME`、`P8 10 READ KERNEL`、`P8 11 PARSE KERNEL`、`P8 12 READ ADT`、`P8 13 READ TRUSTCACHE`、`P8 14 VIDEO / MEMORY`、`P8 15 BEFORE MAP`
   - `DARWINBOOT: ARM64 va=0xFFFFFFF007004000 pa=0x8c0004000 args=0x8c595c000 entry=0x...`
   - `DARWINBOOT: video base=0xE3940000 display=1 row=4944 width=1236 height=2750 depth=32`
   - `DARWINBOOT: command line: -v debug=0x14e cpus=1`
   - `DARWINBOOT: inputs validated; exiting boot services`
3. 左上角及左侧新增帧缓冲色条（从上到下）：
   - 品红块（原有 `DarwinBreadcrumb`，行 0–63）：出现
   - **绿色条（A，行 64–127）**：出现 → 已执行到 XNU `start_first_cpu` 第一条指令
   - **黄色条（B，行 128–191）**：出现 → `create_bootstrap_mapping` 完成并越过 `dsb ish`
   - **红色条（C，行 192–255）**：出现 → `common_start` 内 `TCR/TTBR/MAIR/VBAR/PAC_INIT_KEY_STATE` 之后、写 `SCTLR_EL1` 开启 MMU 之前
   - **白色条（D，行 256–319）**：**未出现** → 未走 `Lbootstrap_tables_exhausted` 页表池耗尽路径
   - 右下角绿色小方块（`DarwinEnter`）：出现
4. 屏幕此后保持静止；**没有** `-v` 内核日志、panic 文本或自动重启；主机侧未再出现 adb/fastboot。

## 3. 结论

- 诊断检查点证明 CPU 已实际执行到 XNU 入口并依次完成：`start_first_cpu`（A）→ 自举页表建立及可见性同步（B）→ `common_start` 的平台/页表控制寄存器与 PAC 密钥初始化（C 之前）。
- 停住位置在 **C 之后**：最早可能是 `MOV64 x0, SCTLR_EL1_DEFAULT` / `MSR_SCTLR_EL1_X0` / `isb sy` 开启 MMU 处，或 MMU 开启后的 `APPLY_TUNABLES`、返回 `arm_init`、`arm_vm_init`、平台/视频控制台初始化等更晚阶段；尚未进一步区分。
- 未触发页表池耗尽保护（无 D）。下一批诊断需要覆盖 **MMU 开启后**的检查点（或先离线核对开启 MMU 后的地址映射/异常向量/TTBR 配置），但在那之前需先恢复设备。
- 仍不能声称 XNU 成功启动；只能确认到达 C 标记。

## 4. 设备恢复状态

- 待恢复：当前设备仍停在诊断内核静止画面；需用户手动进入 bootloader fastboot 后执行 `scripts/rollback-vendor-boot.py --target stock --commit` 恢复原厂 `vendor_boot_a`（`0bf4a80a…`）。恢复后更新本节并记录回退日志。
