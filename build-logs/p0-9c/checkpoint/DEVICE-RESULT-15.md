# P0-9C 第十五轮真机结果与第十六轮 get_lockdown_mode_state pin（2026-12-17）

## 1. 第十五轮真机

- 测试脚本：`C:\Users\25092\AppData\Local\Temp\opencode\device15_test.ps1`；日志 `build-logs/p0-9c/device-checkpoint15-20261217-064444.log`（退出码 0）。
  - 设备检查：`5a3e2d70 fastboot`、`product: chenfeng`、`current-slot: a`、`is-userspace: no`、`partition-size:vendor_boot_a: 0x6000000`
  - 候选：`out/p09c15-4f1sl2ng/vendor_boot-chenfeng-p09c15-amfi-platform-fix.img`，SHA-256 `d0eafefadf95334e34bb0ba04934bd2a90bc4b9674bd068584584523f2258476`（100,663,296 B）
  - 仅写 `vendor_boot_a`：`Sending 'vendor_boot_a' OKAY`、`Writing 'vendor_boot_a' OKAY`，退出码 0
  - 临时引导：`out/Mu-chenfeng-p08-keys.img`（`fa1cea74…`），`Sending 'boot.img' OKAY`、`Booting OKAY`，退出码 0
- 用户照片（`opencode.db` 消息 `msg_28108e6a8001jzwhXIUcx6RVYJ`，原始下载 `C:\Users\25092\Downloads\1797461159892.jpg`、`1797461159915.jpg`；提取到 `C:\Users\25092\AppData\Local\Temp\opencode\photos15\p15_0.jpg`、`p15_1.jpg`，1500×2000 正立，裁剪 `p15_panic1.png`、`p15_panic2.png` 等）：
  - 第十五轮 `/chosen amfi-only-platform-code = <1>` 修复生效：AMFI 越过缺失属性检查，日志新增：
    - `IntUIDEnforcement: /product is missing udid-version`
    - `AMFI: queried model name from device tree: Xiaomi Civi 4 Pro`
    - `calling mpo_policy_init for AMFI`
    - `Security policy loaded: Apple Mobile File Integrity (AMFI)`
  - 前序日志保持：corecrypto v27.0 / FIPS POST 全部 PASS、`corecrypto_kext_start completed successfully`、IONVRAM、swapfile 线程、lockdown_mode off、`Darwin Image4 Extension Version 7.0.8`、`Security policy loaded: AppleImage4 hooks`、`AppleImage4: no legacy blob present`、全部 magazine nonce slot 失败、`AppleImage4: root power domain not yet available: 19`、`Image4: unable to setup /chosen/asmb node`。
  - 随后再次 `P9C UNMAPPED`（预链接桩未配对，不是真实内核 panic）：
    - 短行：`R0 ffff`、`R1 fff0`、`R2 0920`、`R3 94a8` → 返回地址 `0xfffffff0092094a8`
    - `X0 0x00000000`、`X1 0x00000001`
    - 调用点 `0xfffffff0092094a4`（`bl 0xfffffff00922c878`）位于 `com.apple.driver.AppleMobileFileIntegrity` `__TEXT_EXEC`（`0xfffffff009201820..0xfffffff00922d028`），紧随 `Security policy loaded: Apple Mobile File Integrity (AMFI)` 之后
    - 桩 `0xfffffff00922c878` → 导入槽 `0xfffffff0080c81f0`；原厂 24A446 槽值 `0x801100000411a968` → 目标 `0xfffffff00b11e968`
  - 目标函数身份：原厂 `0xfffffff00b11e968` 为 `com.apple.kernel` `__TEXT_EXEC` 函数起点，大小 `0xb8`=184 B，SHA-256 `1300f589677c31f825172fef97d1279546653d548347b04326a81e3bcbdeaab5`。反汇编显示其获取 `lockdown_mode_init_mtx`、检查 `lockdown_mode_init_done`，未完成时以等待串 `"get_lockdown_mode_state"` 调用 `msleep`，解锁后返回 `lockdown_mode_state`；对应 `bsd/kern/lockdown_mode.c:87` 的 `get_lockdown_mode_state()`。原生符号 `_get_lockdown_mode_state`（候选内核 `0xfffffff00b10990c`，同源代码语义：`lck_mtx_lock`、等待 `lockdown_mode_init_done`、`lck_mtx_unlock`、读取 `lockdown_mode_state`）。
  - `prelink.log` 中该目标仅对 `com.apple.driver.AppleMobileFileIntegrity` 为 stubbed。

## 2. 第十六轮修复准备

- 在第十五轮 187 条 fixture 基础上追加 1 条 reviewed pin（第 188 条）：
  - 新 fixture：`build-logs/p0-9c/checkpoint/iphone-pins13/fileset-24A446-iphone-fa07057b-symbols.json`
  - 条数：188 函数 / 22 数据 / 1 site
  - SHA-256：`e7de5b48749ab9afb41d0e2e5e27fdb151cfe79deaa818e4278f80fcc576e323`
  - 新增：`0xfffffff00b11e968`（size 184，sha `1300f589…`）→ `_get_lockdown_mode_state`
- 旧 fixture 与 `prelink-regression.json` 未改；`trigger-private-build13.sh` 分发私有仓 run `49924634169`（2026-12-17 06:47:53 CST 起）并成功（约 7 分钟）：
  - 预链接结果：`reviewed anchors: 188`、`reviewed data: 22`、`unresolved closure references: 281; stubbed functions: 861`（第十五轮 862，减少 1）；回归策略未放宽且通过。
  - artifact 通过 FluxDown 下载校验并删除（`build-logs/p0-9c/checkpoint/fetch-49924634169.log`，末尾 `FETCH_VERIFY_DONE`，删除 artifact `17058677051`、`17057513529`）；CI `loader-header-verify.log` size 93,700,096 B / SHA-256 `3f1d7805aae342ea7d44ea08587001f46bd2d081e07b1360d27167202ca17ca8` / `PlaceImage PASS`。
  - 新内核：`out/firstboot-p09c16-lockdown/kernel.macho`（`3f1d7805…`）；`verify_checkpoint7_kernel.py` PASS。
  - 槽复核：`0xfffffff0080c81f0` → `0xfffffff00b10990c` = `_get_lockdown_mode_state`（不再指向 `_unixnu_fileset_unmapped`）；旧槽 `0xfffffff0080c8378` 仍指向 `_os_log_create`、`0xfffffff0080c7ea8` 仍指向 `OSMetaClass` 构造。
- 第十六轮候选打包：`diagnostics/p09c/pack_checkpoint16.py`（WSL 退出码 0，日志 `build-logs/p0-9c/checkpoint/pack-checkpoint16.log`）；ADT 沿用第十五轮 `out/p09c15-fix/kernel.macho.adt`（`fcbfefe4…`）
  - 候选：`out/p09c16-jlalil20/vendor_boot-chenfeng-p09c16-lockdown-fix.img`，100,663,296 B，SHA-256 `54db022a753f7180e9011dc62eaddd741193c47d8cd9109c0578e204036d9ca7`
  - manifest：`out/p09c16-jlalil20/manifest.json`，SHA-256 `5fa40f7f402d66a9eed5b424a82a2370615e96eecd3f6197ccc6cd78e4480623`
  - 载荷：kernel `3f1d7805…`、ADT `fcbfefe4…`、trustcache `d716524c…`、toml `e7bb96c7…`；ramdisk 29,473,008 B、fsck PASS、`chunks_verified: 96`、双解码器 `BaseUefiDecompressLib` + `TianoCompress`；门禁矩阵 `NO_SLOT/NO_SLOT/INVALID_BUNDLE/ACCEPT`；ADT 配对门禁 `INVALID_BUNDLE/ACCEPT`；vbmeta 保留（签名未验证），`device_tested=false`。原始内核（`170b7605…`）与第七至十五轮产物均未覆盖。
- 设备状态：用户要求“先恢复安卓”后，已仅用 `scripts/rollback-vendor-boot.py --target stock --serial 5a3e2d70 --commit --log build-logs/p0-9c/rollback-stock-20261217-064944.log` 恢复原厂 `vendor_boot_a`（`0bf4a80a…`，退出码 0）并 `fastboot reboot`（退出码 0）；`adb devices` 确认 `5a3e2d70 device`，已回到安卓系统。当前未刷第十六轮；若测试需用户手动进入 fastboot 后只写 `vendor_boot_a` 刷 `out/p09c16-jlalil20/vendor_boot-chenfeng-p09c16-lockdown-fix.img` 并临时引导 `out/Mu-chenfeng-p08-keys.img`。
