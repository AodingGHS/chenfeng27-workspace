# P0-9C 第八轮真机结果与第九轮 IOLockAlloc reviewed pin（2026-12-15）

## 1. 第八轮真机（ADT AAPL,phandle 修复，已获用户授权）

- 用户回复“好了”确认手动进入 fastboot 后执行：
  - 设备检查：`5a3e2d70 fastboot`、`product: chenfeng`、`current-slot: a`、`is-userspace: no`、`partition-size:vendor_boot_a: 0x6000000`
  - 候选校验：`out/p09c8-9etquyy7/vendor_boot-chenfeng-p09c8-fix.img`，SHA-256 `fe5eaf0e20e6a3e631482c0b0f834337765e7e40fc6f8bde1625d3a066fc8730`
  - 只写 `vendor_boot_a`：`Sending 'vendor_boot_a' (98304 KB) OKAY`、`Writing 'vendor_boot_a' OKAY`，退出码 0
  - 临时引导：`out/Mu-chenfeng-p08-keys.img`（`fa1cea74…`），`Sending 'boot.img' OKAY`、`Booting OKAY`，退出码 0
  - 日志：`build-logs/p0-9c/device-checkpoint8-20261215-233138.log`
- 照片（从 `opencode.db` 用户消息 `msg_27a5680aa001IrOIXPLa17ukkM` 提取 5 张到 `C:\Users\25092\AppData\Local\Temp\opencode\photos8\p8_*.jpg`，旋转 180° 后查看/裁剪）：
  - 日志已推进过第七轮的 IODTMapInterruptsSharing data abort，进入完整 IOKit/BSD 启动早期：
    - `corecrypto_kext_start completed successfully`、全部 FIPS POST PASSED（60 ms）
    - `Boot Stage 2 version:`
    - `IONVRAM.cpp:start:1447 - ...`、`IONVRAM.cpp:initImageFormat:1506 - NVRAM size is 8192 bytes`、`IONVRAM.cpp:getNVRAMProperties:1340 - _bankSize=0x2000, _bankCount=0x1, _currentBank=0`
    - `IONVRAMCHRPHandler.cpp:...` 反序列化、`va: creating swapout thread`、`va: creating swapfile creation thread`、`va: creating swapfile GC thread`
    - `lockdown_mode: lockdown mode in nvram is off`
  - 证明 ADT 修复生效：`AAPL,phandle` 使中断父节点解析不再为 NULL，启动越过第七轮 panic 并进入模块/类初始化阶段。

## 2. 第八轮 panic 精确解析

照片中去重影/放大后的短行（`printf` 单字符输出，不重影）：

```
P9C UNMAPPED
R0 ffff
R1 fff0
R2 09fa
R3 b8b8
X0 fffffff0 0b9513a0
...
panic(cpu 0 caller ...): fileset: original component called an unmapped kernel function
from 0xfffffff009fab8b8 (x0 0xfffffff00b9513a0 x1 ...)
```

- `R0..R3` 拼成返回地址 `0xfffffff009fab8b8`；其调用点为 `0xfffffff009fab8b4`：
  - 该调用位于 `com.apple.iokit.IOCryptoAcceleratorFamily` 的 `__TEXT_EXEC`（范围 `0xfffffff009fa8a40..0xfffffff009fac600`）内，偏移 `+0x2e74`。
  - 调用指令为 `bl 0xfffffff009fac2e0`（组件内 `__auth_stubs` 桩）；桩读取导入槽 `0xfffffff00827cd08`。
- 导入槽解析：
  - 候选镜像槽值 `0x8011000004405a14`，指向 `_unixnu_fileset_unmapped`（诊断补丁的 panic 桩）。
  - 原厂 24A446（`ios27/inputs/24A446/d93ap/kernelcache.decompressed`，SHA-256 `fa07057b…`）槽值 `0x80110000042b58e4`，目标 VA = 原厂基址 `0xfffffff007004000` + `0x042b58e4` = `0xfffffff00b2b98e4`。
  - `0xfffffff00b2b98e4` 位于原厂 `com.apple.kernel` 的 `__TEXT_EXEC`（`0xfffffff00ab48000..`），是 16 字节函数：
    ```
    bti c
    adrp x8, page
    ldr  x0, [x8, #offset]   ; 加载 IOLockGroup
    b    0xfffffff00abd4dcc  ; 尾调用 lck_mtx_alloc_init
    ```
    原始字节 `5f2403d5c82600b0007941f9376de417`，SHA-256 `f33736a7746d182687f53bd8a5b909de48d5d7cc33854b0a2035e5faf0a05c37`。
  - 该函数语义对应 `IOLockAlloc()`（`iokit/Kernel/IOLocks.cpp:54`：`return lck_mtx_alloc_init(IOLockGroup, LCK_ATTR_NULL);`）；原生内核中符号 `_IOLockAlloc` 位于 `0xfffffff00b2a69b4`，同样加载 `IOLockGroup`、清零 `x1`（`LCK_ATTR_NULL`）并尾调用原生 `_lck_mtx_alloc_init`（`0xfffffff00ab83e58`）。
  - 相邻的 `IOLockFree`（`0xfffffff00b2b98f4`，60 字节）已在第七轮 fixture 中，而 16 字节的 `IOLockAlloc` 因形状差异未被自动配对，落在 `prelink.log` 的 `stubbed ... 0xfffffff00b2b98e4` 列表（多个组件共用，包括 `com.apple.iokit.IOCryptoAcceleratorFamily`）。
- 调用上下文：`IOCryptoAcceleratorFamily` 模块类初始化函数（`0xfffffff009fab830`）依次构造 `IOAESAccelerator`、`IOAESAcceleratorCommand` 的 `OSMetaClass` 后，调用 `IOLockAlloc()` 并把返回锁指针存入 `0xfffffff00b9513c8`；此时导入槽仍指向 `_unixnu_fileset_unmapped`，触发 panic。
- 说明：该 panic 与 ADT/中断无关；ADT 修复已使启动大幅前进到 IOKit/BSD 早期。prelink fixture 仍保持严格校验，不放宽 `prelink-regression.json`。

## 3. 第九轮修复：新增 1 条 reviewed pin（原始 16 字节 IOLockAlloc thunk）

- 在第七轮 180 条 fixture 基础上追加 1 条人工复核 pin（不覆盖旧 fixture）：
  - 新 fixture：`build-logs/p0-9c/checkpoint/iphone-pins8/fileset-24A446-iphone-fa07057b-symbols.json`
  - 条数：181 函数 / 22 数据 / 1 site
  - SHA-256：`398f95ebd1983715faaf2466677904ed9dcd5d12cf694bc3e3f91c8b6a9db3a2`
  - 新增条目：
    - `original`: `0xfffffff00b2b98e4`
    - `original_size`: 16
    - `original_sha256`: `f33736a7746d182687f53bd8a5b909de48d5d7cc33854b0a2035e5faf0a05c37`
    - `native_symbol`: `_IOLockAlloc`
    - evidence：记录 IOLockGroup 全局加载、尾调用 `lck_mtx_alloc_init`、原生 `_IOLockAlloc` 对照、第八轮调用点 `0x9fab8b4`/返回地址 `0x9fab8b8`/槽 `0x827cd08` 及相邻 `IOLockFree` 已 pin 的依据。
- 保留前 180 条（含第七轮 9 条已知 pin）；旧目录 `iphone-pins/` 文件未改。
- 预链接回归策略 `prelink-regression.json` 未放宽；由私有仓构建验证传播是否满足原策略（若出现新 stub 越界，只允许以人工复核 pin 方式解决，仍不放宽策略）。
- 新的私有仓分发脚本：`build-logs/p0-9c/checkpoint/trigger-private-build8.sh`（基于 stage7 脚本，只替换 fixture base64/目标摘要和日志名），分发日志 `private-dispatch8.log`。
- 远程私有构建：`AodingGHS/UniXNU-private-build` run `49580542952`（2026-12-15 23:47 CST 触发）；使用相同诊断补丁 `p09c6-checkpoint.patch`（`3c4f8bd1…`）。
  - attempt 1（23:47–00:02 CST）与 attempt 2（00:03–00:18 CST）均在排队约 15 分钟后因 GitHub hosted macOS runner 容量不足未获取到机器而失败取消（annotation: `The job was not acquired by Runner of type hosted even after multiple attempts`，无构建步骤、无 artifact）；日志分别保留为 `fetch-49580542952-attempt1-capacity.log`、`fetch-49580542952-attempt2-capacity.log`。
  - attempt 3、4 同样在排队约 15 分钟后因同样 runner 容量不足被取消（日志 `fetch-49580542952-attempt3-capacity.log`、`attempt4-capacity.log`）；随后由后台重试脚本 `retry-private-build8-flux.sh` 每 30 分钟重跑一次。
  - attempt 8 于 `2026-12-16 03:07:48 CST` 开始执行并于 `03:15:21 CST` 成功（`completed/success`）：`reviewed anchors: 181`、`reviewed data: 22`、`unresolved closure references: 281; stubbed functions: 876`（较第七轮 892 减少 16）；预链接回归策略通过，未放宽。
  - artifact 已通过 FluxDown 本地 RPC 下载、校验并删除；fetch 日志末尾 `FETCH_VERIFY_DONE`。CI `loader-header-verify.log`：size 93,700,096 B、SHA-256 `25c82231a71a5a2e5de930c052db4f7b53ede7d8c45a362c9af0a4cfa4d71091`、`PlaceImage PASS`。
  - 新内核：`out/firstboot-p09c9-iolock/kernel.macho`（`25c82231…`）；`verify_checkpoint7_kernel.py` PASS（诊断标记/短行/控制台符号齐全；原内核与 stage1–6 未改）。
  - 二进制复核：导入槽 `0xfffffff00827cd08` 原始值 `b4292a0400001180`，目标 = 基址 `0xfffffff007004000` + `0x042a29b4` = `0xfffffff00b2a69b4`，即新内核 `_IOLockAlloc`（不再是 `_unixnu_fileset_unmapped`）。

### 第九轮候选打包

- 打包脚本：`diagnostics/p09c/pack_checkpoint9.py`（SHA-256 `8b7d2992ecf6edc9b59f5a275d1bdb698acc1498a7c5a46d5c4689ee609c2d7b`），WSL 执行退出码 0。
- 新候选：`out/p09c9-4pueajzx/vendor_boot-chenfeng-p09c9-iolock-fix.img`
  - 大小 100,663,296 B，SHA-256 `9aa2f337805a927b22362e6d60ac970235b64552699650dc76fda29f6352e4cf`
  - manifest：`out/p09c9-4pueajzx/manifest.json`，SHA-256 `bde2fc89adec6ba88893f492861f26a62af1a9d677d44b8ffb4da7168e97dacf`
  - 载荷：kernel `25c82231…`（第九轮）、ADT `5acce87a61fdace9de510c1ce30820a2a490982594d7a0a06f0cd6e211a0dce8`（第八轮 ADT 修复保留）、trustcache `d716524c…`、toml `e7bb96c7…`
  - 门禁：ramdisk 29,472,912 B、FAT fsck PASS、96 块回放 `chunks=96 failures=0`、独立解码一致；原 4 组配对门禁 `NO_SLOT/NO_SLOT/INVALID_BUNDLE/ACCEPT`；新 ADT 配对门禁 `INVALID_BUNDLE/ACCEPT`；`vbmeta` 保留（签名未验证），`device_tested=false`。
  - 原有内核 `170b7605…`、第七/八轮内核与候选均保留未覆盖。

## 4. 当前设备状态（用户指示恢复安卓）

- 用户随后指示“先恢复安卓吧，我去睡觉了”；确认设备在 fastboot 后仅执行单槽回退：
  - `python scripts/rollback-vendor-boot.py --target stock --serial 5a3e2d70 --commit --log build-logs/p0-9c/rollback-stock-20261216-002239.log`，退出码 0；`product: chenfeng`、`current-slot: a`、`is-userspace: no`、`partition-size:vendor_boot_a: 0x6000000`；写入原厂 `C:\cf\restore\vendor_boot-stock.img`（SHA-256 `0bf4a80a28ee09168bcc5b99d56c07d0372dd6e2a1167b55f88a4950acecfdab`，100,663,296 B），`Sending 'vendor_boot_a' OKAY`、`Writing 'vendor_boot_a' OKAY`；未写 B 槽、misc、metadata、userdata，未使用旧 restore 脚本。
  - `fastboot -s 5a3e2d70 reboot`，`Rebooting OKAY`，退出码 0，日志 `build-logs/p0-9c/rollback-stock-20261216-002239-reboot.log`。
- 设备已恢复原厂 `vendor_boot_a` 并重启；第九轮候选 `out/p09c9-4pueajzx/vendor_boot-chenfeng-p09c9-iolock-fix.img`（`9aa2f337…`）离线完成，按“待定”处理，不自动刷机。后续上机仍需用户明确确认并手动进入 fastboot；候选只写 `vendor_boot_a` 并临时引导 `out/Mu-chenfeng-p08-keys.img`；回退仍仅使用 `scripts/rollback-vendor-boot.py --target stock`。
