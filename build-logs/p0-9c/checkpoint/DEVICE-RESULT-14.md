# P0-9C 第十四轮真机结果与第十五轮 /chosen amfi-only-platform-code 修复（2026-12-17）

## 1. 第十四轮真机

- 测试脚本：`C:\Users\25092\AppData\Local\Temp\opencode\device14_test.ps1`；日志 `build-logs/p0-9c/device-checkpoint14-20261217-063456.log`（退出码 0）。
  - 设备检查：`5a3e2d70 fastboot`、`product: chenfeng`、`current-slot: a`、`is-userspace: no`、`partition-size:vendor_boot_a: 0x6000000`
  - 候选：`out/p09c14-60esuuu8/vendor_boot-chenfeng-p09c14-oslog-fix.img`，SHA-256 `b1bd18a4c4e7ee5241487ace16bf81b6fee2e62ca1cbec65ca4d0f3a276643e3`（100,663,296 B）
  - 仅写 `vendor_boot_a`：`Sending 'vendor_boot_a' OKAY`、`Writing 'vendor_boot_a' OKAY`，退出码 0
  - 临时引导：`out/Mu-chenfeng-p08-keys.img`（`fa1cea74…`），`Sending 'boot.img' OKAY`、`Booting OKAY`，退出码 0
- 用户照片（`opencode.db` 消息 `msg_2810008d9001aRg3GR0D3wDg7h`，原始下载 `C:\Users\25092\Downloads\1797460583635.jpg`、`1797460583660.jpg`；提取到 `C:\Users\25092\AppData\Local\Temp\opencode\photos14\p14_0.jpg`、`p14_1.jpg`，1500×2000 正立，裁剪 `p14_panic_*.png`、`p14_l1_tail.png`、`p14_l2_zoom.png` 等）：
  - 第十四轮 `os_log_create` pin 生效：**不再出现 `P9C UNMAPPED` / 预链接桩 panic**；日志推进到与第十三轮相同的 Image4 阶段后，转为真实内核 panic：
    - `panic(cpu 0 caller 0xfffffff00922b2b0): "AMFI: no amfi-only-platform-code device tree node!" @AppleMobileFileIntegrity.cpp:5508`
  - 其余日志保持：corecrypto v27.0 / FIPS POST 全部 PASS、`corecrypto_kext_start completed successfully`、IONVRAM、swapfile 线程、lockdown_mode off、`Darwin Image4 Extension Version 7.0.8`、`Security policy loaded: AppleImage4 hooks`、`AppleImage4: no legacy blob present`、全部 magazine nonce slot 失败、`AppleImage4: root power domain not yet available: 19`、`Image4: unable to setup /chosen/asmb node`。

### Panic 解析

- 调用者 `0xfffffff00922b2b0` 位于 `com.apple.driver.AppleMobileFileIntegrity` `__TEXT_EXEC`（`0xfffffff009201820..0xfffffff00922d028`），即 AMFI 内部 panic 小包装函数 `0xfffffff00922b284` 在 `0xfffffff00922b2ac` 调用 panic 后的返回地址；该包装使用 `AppleMobileFileIntegrity.cpp:5508` 与字符串 `"AMFI: no amfi-only-platform-code device tree node!"`（字符串表 `0xfffffff0076553c7`）。
- 调用来源：AMFI `_initializeAppleMobileFileIntegrity()` 在 `0xfffffff00920f940` 取得 `/chosen`，在 `0xfffffff00920f980` 以属性名 `amfi-only-platform-code`（字符串 `0xfffffff0076553af`）调用 `IORegistryEntry::getProperty`；返回 NULL 即走上述 panic。
- 属性语义：存在时 AMFI 要求其 OSData 长度为 4 字节（否则 panic `"AMFI: amfi-only-platform-code has unexpected size (%u)!"`，`AppleMobileFileIntegrity.cpp:5513`），读取首 4 字节按 `value == 0` 计算 AMFI `__DATA` 字节 `0xfffffff0080c33d1`；该字节为 0 时 AMFI 输出 `AMFI: disabling local signing due to allow3rdParty = false`。因此 `amfi-only-platform-code = <1>` 保持严格 platform-code 策略（allow3rdParty=false），与既有 UniXNU 合成 DT 夹具 `build-logs/make-chenfeng-adt.py` 中的 `('amfi-only-platform-code', struct.pack('<I', 1))`（注释“Strict policy for the original AMFI: platform code only”）一致。

## 2. 第十五轮 ADT 修复（无需重新编译内核）

- 新脚本 `diagnostics/p09c/patch_adt_chosen_amfi_platform.py`（SHA-256 `a72edb9f565bb3f71ab66439fa87f0ae9609565f9c5eeea5c8a6c0ae1742871e`）：
  - 输入：第十一轮 ADT `out/p09c11-fix/kernel.macho.adt`（`6548e92b…`，10,692 B，已有 `AAPL,phandle` 与 `/chosen crypto-hash-method`）
  - 输出：`out/p09c15-fix/kernel.macho.adt`（10,732 B，SHA-256 `fcbfefe4fd0ee158e9c39fb397d36cba1553f0886d59134fa69106d11d525cfa`）
  - 仅在 `/chosen` 末尾插入一条属性 `amfi-only-platform-code = 01000000`（u32=1），位于文件偏移 9084；其余节点、属性、随机种子、TrustCache 槽位逐字节不变。
  - 内核沿用第十四轮 `out/firstboot-p09c14-oslog/kernel.macho`（`477e120b…`，187 条 reviewed anchors），本轮不需要私有构建。
- 第十五轮候选打包：`diagnostics/p09c/pack_checkpoint15.py`（WSL 退出码 0，日志 `build-logs/p0-9c/checkpoint/pack-checkpoint15.log`）
  - 候选：`out/p09c15-4f1sl2ng/vendor_boot-chenfeng-p09c15-amfi-platform-fix.img`，100,663,296 B，SHA-256 `d0eafefadf95334e34bb0ba04934bd2a90bc4b9674bd068584584523f2258476`
  - manifest：`out/p09c15-4f1sl2ng/manifest.json`，SHA-256 `b06bba789d84b83aa90a1948507255345790350dec3f02ad4954e7caa8d34377`
  - 载荷：kernel `477e120b…`、ADT `fcbfefe4…`、trustcache `d716524c…`、toml `e7bb96c7…`；ramdisk 29,473,000 B、fsck PASS、`chunks_verified: 96`、双解码器 `BaseUefiDecompressLib` + `TianoCompress`；门禁矩阵 `NO_SLOT/NO_SLOT/INVALID_BUNDLE/ACCEPT`；ADT 配对门禁 `INVALID_BUNDLE/ACCEPT`；vbmeta 保留（签名未验证），`device_tested=false`。原始内核（`170b7605…`）与第七至十四轮产物均未覆盖。
- 设备当前仍停在第十四轮 panic 画面，`vendor_boot_a` 为第十四轮候选；未恢复未刷机。若需恢复安卓，仅使用 `scripts/rollback-vendor-boot.py --target stock`；若测试第十五轮，需用户手动进入 fastboot 后只写 `vendor_boot_a` 刷 `out/p09c15-4f1sl2ng/vendor_boot-chenfeng-p09c15-amfi-platform-fix.img` 并临时引导 `out/Mu-chenfeng-p08-keys.img`。
