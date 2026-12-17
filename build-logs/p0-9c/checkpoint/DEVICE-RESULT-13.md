# P0-9C 第十三轮真机结果与第十四轮 os_log_create pin（2026-12-16）

## 1. 第十三轮真机

- 测试脚本：`C:\Users\25092\AppData\Local\Temp\opencode\device13_test.ps1`；日志 `build-logs/p0-9c/device-checkpoint13-20261216-204459.log`（退出码 0）。
  - 设备检查：`5a3e2d70 fastboot`、`product: chenfeng`、`current-slot: a`、`is-userspace: no`、`partition-size:vendor_boot_a: 0x6000000`
  - 候选：`out/p09c13-ahndpoll/vendor_boot-chenfeng-p09c13-osmetaclass-fix.img`，SHA-256 `ecdeb0916367143e76d1d286cb186e7e1340a1463f3c9413cdc350499a1125c9`（100,663,296 B）
  - 仅写 `vendor_boot_a`：`Sending 'vendor_boot_a' OKAY`、`Writing 'vendor_boot_a' OKAY`，退出码 0
  - 临时引导：`out/Mu-chenfeng-p08-keys.img`（`fa1cea74…`），`Sending 'boot.img' OKAY`、`Booting OKAY`，退出码 0
- 用户照片（`opencode.db` 消息 `msg_27ee3eb06001HittSrU5t85AHk`，原始下载 `C:\Users\25092\Downloads\1797425182180.jpg`、`1797425182201.jpg`；提取到 `C:\Users\25092\AppData\Local\Temp\opencode\photos13\p13_0.jpg`、`p13_1.jpg`，旋转/裁剪 `p13_*_cw.png`、`p13_*_ccw.png`、`p13_short.png`）：
  - 第十三轮 OSMetaClass 构造函数 pin 生效：不再在 `OSDetachedCertificates` 类注册的 `0xfffffff009214fa8` 处触发桩；
  - 日志推进：corecrypto v27.0 / 全部 FIPS POST PASS、`corecrypto_kext_start completed successfully`、IONVRAM、swapfile 线程、lockdown_mode off、`Darwin Image4 Extension Version 7.0.8`、`Security policy loaded: AppleImage4 hooks`、`AppleImage4: no legacy blob present`、全部 magazine nonce slot 失败、`AppleImage4: root power domain not yet available: 19`、`Image4: unable to setup /chosen/asmb node`；
  - 随后再次 `P9C UNMAPPED`：
    - 短行：`R0 ffff`、`R1 fff0`、`R2 0920`、`R3 a07c` → 返回地址 `0xfffffff00920a07c`
    - `X0 0xfffffff007652f15`（`"com.apple.MobileFileIntegrity"`）、`X1 0xfffffff007652f33`（`"library_validation_failure"`）
    - 调用点 `0xfffffff00920a078`（`bl 0xfffffff00922cb88`）位于 `com.apple.driver.AppleMobileFileIntegrity` `__TEXT_EXEC`（`0xfffffff009201820..0xfffffff00922d028`）函数 `0xfffffff00920a05c`；该函数调用 `os_log_create(subsystem, category)`，将返回的 log handle 在非空时存入全局，空时回退默认 handle。
    - 桩 `0xfffffff00922cb88` → 导入槽 `0xfffffff0080c8378`；候选槽值 `0x8011000004405a14` → `_unixnu_fileset_unmapped`（`0xfffffff00b409a14`）；原厂 24A446 槽值 `0x801100000429182c` → 目标 `0xfffffff00b29582c`。
  - 目标函数身份：原厂 `0xfffffff00b29582c` 为 `com.apple.kernel` `__TEXT_EXEC` 函数起点，大小 `0x54c`=1356 B，SHA-256 `e7f3c07ac721b5eadcc52c726a4442ebb99f91624b6822e7ba6da09241f31c62`。函数保存 x0=subsystem/x1=category，读取 firehose tracepoint 时间戳（`mrs x24, S3_4_C15_C10_6`），检查 `os_log_disabled`，在栈上零初始化 `os_log_subsystem`，用 128 字节上限截断 subsystem/category（`cmp #128` / `csinc`），查找或分配 log handle、插入 cache 并注册 subsystem，对应 `libkern/os/log.c:611` 的 `os_log_create`；原生符号 `_os_log_create`（候选内核 `0xfffffff00b279ff0`，大小 `0x494`=1172 B，语义一致：`firehose_tracepoint_time` 与 `os_log_subsystem_init` 内联，同为 128 字节截断和 cache 查找/插入）。
  - `prelink.log` 中该目标对 `com.apple.driver.AppleARMPlatform`、`com.apple.driver.AppleMobileFileIntegrity`、`com.apple.iokit.IOAVFamily`、`com.apple.iokit.IOHIDFamily`、`com.apple.security.sandbox` 均为 stubbed。

## 2. 第十四轮修复准备

- 在第十三轮 186 条 fixture 基础上追加 1 条 reviewed pin（第 187 条）：
  - 新 fixture：`build-logs/p0-9c/checkpoint/iphone-pins12/fileset-24A446-iphone-fa07057b-symbols.json`
  - 条数：187 函数 / 22 数据 / 1 site
  - SHA-256：`28afbb01a5d8a50879d4c18e88720d678cfb77fd1f4fe3624ec3e6aaa9af1eb7`
  - 新增：`0xfffffff00b29582c`（size 1356，sha `e7f3c07a…`）→ `_os_log_create`
- 旧 fixture 与 `prelink-regression.json` 未改；`trigger-private-build12.sh` 分发私有仓 run `49800892630`（2026-12-16 20:51:40 CST 起）并成功（约 7–8 分钟）：
  - 预链接结果：`reviewed anchors: 187`、`reviewed data: 22`、`unresolved closure references: 281; stubbed functions: 862`（第十三轮 867，减少 5）；回归策略未放宽且通过。
  - artifact 通过 FluxDown 下载校验并删除（`build-logs/p0-9c/checkpoint/fetch-49800892630.log`，末尾 `FETCH_VERIFY_DONE`，删除 artifact `17001371065`、`17000403063`）；CI `loader-header-verify.log` size 93,700,096 B / SHA-256 `477e120bfd8b966947feeae9605e0702fa73fa57b2e64ad14035ad8e558e1496` / `PlaceImage PASS`。
  - 新内核：`out/firstboot-p09c14-oslog/kernel.macho`（`477e120b…`）；`verify_checkpoint7_kernel.py` PASS。
  - 槽复核：`0xfffffff0080c8378` → `0xfffffff00b279ff0` = `_os_log_create`（不再指向 `_unixnu_fileset_unmapped`）；上一轮槽 `0xfffffff0080c7ea8` 仍指向 `0xfffffff00b239224` = `OSMetaClass` 六参数构造函数。
- 第十四轮候选打包：`diagnostics/p09c/pack_checkpoint14.py`（WSL 退出码 0，日志 `build-logs/p0-9c/checkpoint/pack-checkpoint14.log`）
  - 候选：`out/p09c14-60esuuu8/vendor_boot-chenfeng-p09c14-oslog-fix.img`，100,663,296 B，SHA-256 `b1bd18a4c4e7ee5241487ace16bf81b6fee2e62ca1cbec65ca4d0f3a276643e3`
  - manifest：`out/p09c14-60esuuu8/manifest.json`，SHA-256 `d4cb20eaefbe01fa31497ed5cee75a2154f1a9817dc5750dd4f496ce6bab8870`
  - 载荷：kernel `477e120b…`、ADT `6548e92b…`（保留 AAPL,phandle 与 crypto-hash-method）、trustcache `d716524c…`、toml `e7bb96c7…`；ramdisk 29,472,976 B、fsck PASS、`chunks_verified: 96`、双解码器 `BaseUefiDecompressLib` + `TianoCompress`；门禁矩阵 `NO_SLOT/NO_SLOT/INVALID_BUNDLE/ACCEPT`；新 ADT 配对门禁 `INVALID_BUNDLE/ACCEPT`；vbmeta 保留（签名未验证），`device_tested=false`。原始内核（`170b7605…`）与第七至十三轮产物均未覆盖。
- 设备当前仍停在第十三轮 panic 画面，`vendor_boot_a` 为第十三轮候选；未恢复未刷机。若需恢复安卓，仅使用 `scripts/rollback-vendor-boot.py --target stock`；若测试第十四轮，需用户手动进入 fastboot 后只写 `vendor_boot_a` 刷 `out/p09c14-60esuuu8/vendor_boot-chenfeng-p09c14-oslog-fix.img` 并临时引导 `out/Mu-chenfeng-p08-keys.img`。
