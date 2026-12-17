# P0-9C 第七轮真机结果与第八轮 ADT 修复候选（2026-12-15）

## 1. 第七轮真机（已由用户手动进入 fastboot 并授权）

- 刷入候选：`out/p09c7-j1joj977/vendor_boot-chenfeng-p09c7-fix.img`
  - 大小：100,663,296 字节
  - SHA-256：`5ff688bd6266c1b08ada406e2b91eadfba73a2f97cb61ecdca7654f40f1e5df6`
  - 只写 `vendor_boot_a`：`Sending 'vendor_boot_a' OKAY`、`Writing 'vendor_boot_a' OKAY`，退出码 0
- 临时引导：`out/Mu-chenfeng-p08-keys.img`（`fa1cea74…`，60801），`Booting OKAY`，退出码 0
- 日志：`build-logs/p0-9c/device-checkpoint7-20261215-230117.log`；此前一次预检因 Unicode 路径失败留下 `device-checkpoint7-20261215-230106.log`
- 屏幕照片（高分辨率提取自 `opencode.db` 附件 `msg_27a3b3448001zZy54L2NtSiB7k`）：
  - 原始照片：`C:\Users\25092\AppData\Local\Temp\opencode\photos\photo0.jpg`、`photo3.jpg` 等
  - 旋转/去重影裁剪：`photo3_rot270.png`、`photo3_flat.png`、`clean1.png`、`clean_top.png`、`clean_mid.png`、`clean_bot.png`、`l2n_*.png`、`lr_val_*.png` 等
  - 控制台每个逻辑字符被重复绘制两次；每行 77 个逻辑列，长文本自动回绕，因此解码时按字符对配对并拼接回绕行。
- 屏幕确认的启动进展：
  - `corecrypto_kext_start completed successfully`
  - `fipspost_post:229: all tests PASSED (60 ms)`，所有 `FIPSPOST_KEXT` 测试项均为 `PASSED`
  - 随后进入 XNU panic 文本画面。

## 2. 第七轮 panic 精确解析（纠正此前 `apple_protect_pager_map` 猜测）

照片中去重影并拼接回绕行后，panic 关键文本为：

```
panic(cpu 0 caller 0xfffffff00b4474f8): Kernel data abort. at pc 0xfffffff00b
2ab8a8, lr 0x85ac05f00b2a911c (saved state: 0xfffffff892ba4880)
  x0:  0x0000000000000000 ...
...
  pc:  0xfffffff00b2ab8a8 ...
  far: 0x0000000000000000
```

说明：

- `0xfffffff00b4474f8` 是 `panic_with_thread_kernel_state` 调用 `panic_plain` 的返回地址，不是崩溃调用者。
- 实际崩溃 `pc = 0xfffffff00b2ab8a8`，落在 `_IODTGetICellCounts`（`0xfffffff00b2ab874`）+0x34，即函数开头 `ldr x16, [x0]`（读取 `IORegistryEntry` 虚表）处。
- 原始打印的 `lr = 0x85ac05f00b2a911c` 带 PAC 签名；低 40 位为 `0xf00b2a911c`，还原规范地址为 `0xfffffff00b2a911c`，即 `_IODTMapInterruptsSharing`（`0xfffffff00b2a8d3c`）+0x3e0，紧跟 `bl _IODTGetICellCounts`（调用点 `0xfffffff00b2a9118`）之后。
- 崩溃寄存器 `x0 = 0x0000000000000000`、`far = 0x0000000000000000`，确认为 NULL 解引用导致 `Kernel data abort`，不是此前猜测的 `vm_apple_protect.c:926 Assertion failed: pager->is_ready`。

### 调用链与根因

反汇编第七轮内核（`out/firstboot-p09c7-fix/kernel.macho`，SHA-256 `d1973d02…`）：

```asm
; _IODTMapInterruptsSharing+0x390 附近（内联了 _IODTMapOneInterrupt）
0xfffffff00b2a9100  ...
0xfffffff00b2a910c  sub x1, x29, #88        ; &icells
0xfffffff00b2a9110  sub x2, x29, #84        ; &acells
0xfffffff00b2a9114  mov x0, x26             ; x26 = 0（parent 查找失败路径）
0xfffffff00b2a9118  bl  0xfffffff00b2ab874  ; _IODTGetICellCounts
0xfffffff00b2a911c  ldur w19, [x29, #-84]   ; lr 返回点
```

对应源码 `iokit/Kernel/IODeviceTreeSupport.cpp`：

```c
parent = IODTFindInterruptParent( regEntry, index );
IODTGetICellCounts( parent, &icells, &acells );   // 没有对 parent == NULL 做检查
```

`IODTFindInterruptParent()` 对带 `interrupt-parent = <1>` 的节点调用 `FindPHandle(1)`；而 `AddPHandle()` 只把同时拥有 `#interrupt-cells` 和 `AAPL,phandle` 的节点登记到 `gIODTPHandles`（`gIODTPHandleKey = "AAPL,phandle"`，见 `IODeviceTreeSupport.cpp:512` 与 `:161`）。`FindPHandle()` 在表中查不到 phandle 时返回 NULL。

解析 `out/p09a-0hh8dkb6/kernel.macho.adt`（P0-9B/第七轮均使用，SHA-256 `e2a0a007…`）：

- `/arm-io/intc` 有 `#interrupt-cells = <3>`、`phandle = <1>`、`interrupt-parent = <1>`，但**没有 `AAPL,phandle`**；
- `/arm-io/timer` 有 `interrupts` 和 `interrupt-parent = <1>`；
- XNU 模拟检查结果：`xnu_aapl_phandles = {}`，`/arm-io/timer` 与 `/arm-io/intc` 的 `xnu_parent` 均为 `None`（2 个未解析中断节点）。

因此模板/生成器生成的 ADT 仅有 FDT 拼写 `phandle`，没有 XNU 查找的 `AAPL,phandle`，导致 `IODTFindInterruptParent` 返回 NULL，随后 `IODTGetICellCounts(NULL)` 在读取 `[x0]` 时 data abort。该问题与仓库 `docs/devices/marble-milacy.md`、`kebab-yecw.md`、`venus.md` 记录的已知故障一致。

## 3. 第八轮修复：最小 ADT 补丁（不改内核/预链接/校验）

- 脚本：`diagnostics/p09c/patch_adt_aapl_phandle.py`
  - SHA-256：`c342812d55df8d26b74929228d0751d11979c30ffafc116db8acfd8b255adf43`
- 输入：`out/p09a-0hh8dkb6/kernel.macho.adt`（`e2a0a0077a9ccf2baa76cc1143cbfbd4271f2e89fc2068e82e5a90dd1ed7f9e4`，10,604 字节）
- 输出：`out/p09c8-fix/kernel.macho.adt`
  - 大小：10,644 字节（仅插入 1 个 40 字节属性记录）
  - SHA-256：`5acce87a61fdace9de510c1ce30820a2a490982594d7a0a06f0cd6e211a0dce8`
- 改动：仅向 `/arm-io/intc` 节点属性列表插入 `AAPL,phandle = <0x00000001>`（与已有 `phandle = <1>` 同值）；保留原 `phandle`、`#interrupt-cells`、所有其他属性/节点/字节、随机种子、TrustCache 槽位全部不变。
- 校验：
  - `diagnostics/p09c/inspect_adt_interrupts.py` 在旧 ADT 上：`xnu_aapl_phandles={}`、`unresolved: 2`（退出码 1）
  - 在新 ADT 上：`xnu_aapl_phandles={1: ['/arm-io/intc']}`，`/arm-io/timer` 与 `/arm-io/intc` 的 `xnu_parent` 均为 `/arm-io/intc`，`unresolved: 0`（退出码 0）
- 内核、reviewed fixture（`37e1c90a…`）、`prelink-regression.json` 策略、TrustCache、`unixnu.toml` 均未修改；继续使用第七轮已验证的 `out/firstboot-p09c7-fix/kernel.macho`（`d1973d02b9ea5cd49ed346f1b96c67fde18abf561904fc8afbb8afd705612a62`，一次成功的私有构建 run `49479717870`）。本轮无需远程构建/FluxDown 下载。

## 4. 第八轮候选打包与离线门禁

- 打包脚本：`diagnostics/p09c/pack_checkpoint8.py`
  - SHA-256：`3f1a9ac2cb64ecd8c54aa6c6d47732284d7ee034b9e049cfc67e1fff39bf318b`
  - 执行方式：`wsl.exe -e bash -c "cd '/mnt/e/新建文件夹 (2)' && python3 -B diagnostics/p09c/pack_checkpoint8.py"`，退出码 0
  - 从 P0-9B 已验证候选（`d3d13fe6…`）出发，仅替换 FAT 中 `EFI/UniXNU/kernel.macho` 与 `EFI/UniXNU/kernel.macho.adt`，重复原有解码、压缩、回放、fsck、独立解码与 60801 门禁。
- 新候选：
  - 路径：`out/p09c8-9etquyy7/vendor_boot-chenfeng-p09c8-fix.img`
  - 大小：100,663,296 字节
  - SHA-256：`fe5eaf0e20e6a3e631482c0b0f834337765e7e40fc6f8bde1625d3a066fc8730`
  - 清单：`out/p09c8-9etquyy7/manifest.json`
  - 清单 SHA-256：`66921117cec411b731271f1231aebdea4db2294dc65ea50ef5a50be7e17ea46a`
- 载荷哈希：
  - `EFI/UniXNU/kernel.macho`：`d1973d02b9ea5cd49ed346f1b96c67fde18abf561904fc8afbb8afd705612a62`（与第七轮一致）
  - `EFI/UniXNU/kernel.macho.adt`：`5acce87a61fdace9de510c1ce30820a2a490982594d7a0a06f0cd6e211a0dce8`
  - `EFI/UniXNU/kernel.macho.trustcache`：`d716524c9b09ac7f90aeef97b48f36509c51b3c58ef27d289b90475e12b932d7`
  - `EFI/UniXNU/unixnu.toml`：`e7bb96c7e8644535f267f7900645f4599ecf47de086445ca20931bf3b18d1858`
- 门禁结果：
  - ramdisk 29,472,904 B，FAT fsck PASS，96 块回放 `chunks=96 failures=0`，独立解码三份 FAT 哈希一致
  - 原有 4 组配对门禁：`NO_SLOT/NO_SLOT/INVALID_BUNDLE/ACCEPT`（未变）
  - 新 ADT 配对门禁：新 ADT + P09B TrustCache → `ACCEPT`；新 ADT + P07 旧 TrustCache → `INVALID_BUNDLE`
  - `vbmeta` 保留（签名未验证）；`device_tested=false`
- 保留校验：原 `out/firstboot/kernel.macho`（`170b7605…`）、第七轮候选 `out/p09c7-j1joj977/vendor_boot-chenfeng-p09c7-fix.img`（`5ff688bd…`）、P0-9A/P0-9B ADT 与日志均未改。

## 5. 当前设备状态与下一步

- 设备当前仍停留在第七轮 panic 画面；`vendor_boot_a` 中仍是第七轮候选 `5ff688bd…`；本轮未对设备执行任何读写、刷机或恢复操作（用户未授权本轮上机）。
- 下一轮上机需用户明确确认并手动进入 fastboot，然后仅写 `vendor_boot_a`：
  `out/p09c8-9etquyy7/vendor_boot-chenfeng-p09c8-fix.img`（`fe5eaf0e…`），并临时引导 `out/Mu-chenfeng-p08-keys.img`（`fa1cea74…`）。
- 回退仍仅允许：`scripts/rollback-vendor-boot.py --target stock`；禁止旧 `restore` 脚本。
