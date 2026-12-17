# P0-9C 第十二轮真机结果与第十三轮 OSMetaClass 构造函数 pin（2026-12-16）

## 1. 第十二轮真机

- 用户回复“进入了”确认手动进入 fastboot 后执行（`C:\Users\25092\AppData\Local\Temp\opencode\device12_test.ps1`）：
  - 设备检查：`5a3e2d70 fastboot`、`product: chenfeng`、`current-slot: a`、`is-userspace: no`、`partition-size:vendor_boot_a: 0x6000000`
  - 候选：`out/p09c12-jd5fe1bs/vendor_boot-chenfeng-p09c12-bdev-fix.img`，SHA-256 `f4b86cb42aa9f826aeee55d10eb58b7a19b8f7ace1d4b8e3623dd3248e479d2d`
  - 仅写 `vendor_boot_a`：`Sending 'vendor_boot_a' OKAY`、`Writing 'vendor_boot_a' OKAY`，退出码 0
  - 临时引导：`out/Mu-chenfeng-p08-keys.img`（`fa1cea74…`），`Sending 'boot.img' OKAY`、`Booting OKAY`，退出码 0
  - 日志：`build-logs/p0-9c/device-checkpoint12-20261216-202727.log`
- 照片（`opencode.db` 消息 `msg_27ed4c8e2001KB94y0bS1Z1VIX`，提取到 `C:\Users\25092\AppData\Local\Temp\opencode\photos12\p12_0.jpg`、`p12_1.jpg`，1500×2000 竖向正立）：
  - 第十二轮 bdevsw/cdevsw pins 生效：IOStorageFamily 注册未再触发桩 panic；
  - 日志推进：corecrypto/FIPS POST PASS、IONVRAM、swapfile、`lockdown_mode: lockdown mode in nvram is off`、`Darwin Image4 Extension Version 7.0.8...`、`Security policy loaded: AppleImage4 hooks`、`AppleImage4: no legacy blob present`、全部 magazine nonce slot 失败日志、`AppleImage4: root power domain not yet available: 19`，新增 `Image4: unable to setup /chosen/asmb node`。
  - 随后 `P9C UNMAPPED`：
    - `R0 ffff`、`R1 fff0`、`R2 0921`、`R3 4fa8` → 返回地址 `0xfffffff009214fa8`
    - `X0 fffffff0 0b8e2538`（`0xfffffff00b8e2538`，AMFI `__DATA` 的 OSMetaClass 存储）、`X1 fffffff0 076575f1`（`0xfffffff0076575f1`，字符串 `"OSDetachedCertificates"`）
    - 调用点 `0xfffffff009214fa4` 位于 `com.apple.driver.AppleMobileFileIntegrity` 的 `__TEXT_EXEC`（函数起点 `0xfffffff009214f60`）
    - 调用目标 `0xfffffff00922c1e8`（AMFI `__auth_stubs` 桩）→ 导入槽 `0xfffffff0080c7ea8`
  - 槽解析：候选槽值 `0x8011000004405a14` → `_unixnu_fileset_unmapped`；原厂 24A446 槽值 `0x801100000424847c` → 目标 `0xfffffff00b24c47c`（`com.apple.kernel` `__TEXT_EXEC`，函数起点 `0xfffffff00b24c47c`，大小 `0x70`=112 B，SHA-256 `dbbb696069d51e278e2c6337c55777c40a67a9b126fb8202ad629300c7d8e86c`）。
  - 目标函数身份：`OSMetaClass::OSMetaClass(const char*, const OSMetaClass*, unsigned int, zone_t*, const char*, zone_create_flags_t)` 6 参数构造（`libkern/c++/OSMetaClass.cpp:646`）。调用现场参数：x0=this、x1=className `"OSDetachedCertificates"`、x2=superclass、w3=classSize 112、x4=zone_t* 输出、x5=zone_name `"iokit.OSDetachedCertificates"`、w6=0x02000010；函数体先调用 3 参数 OSMetaClass 构造（`0xfffffff00b24b964`），再在关闭 IOTracking 时调用 `zone_create(x5,w3,ZC_ZFREE_CLEARMEM|w6)`（`0xfffffff00ac44684`）并写入 `[x4]`，返回 this。原生符号为 `__ZN11OSMetaClassC2EPKcPKS_jPP4zoneS1_19zone_create_flags_t`（`0xfffffff00b239224`）。
  - 该目标在 `prelink.log` 中对 `com.apple.driver.AppleMobileFileIntegrity` 与 `com.apple.iokit.IOSurface` 均为 stubbed。

## 2. 第十三轮修复准备

- 在第十二轮 185 条 fixture 基础上追加 1 条 reviewed pin（第 186 条）：
  - 新 fixture：`build-logs/p0-9c/checkpoint/iphone-pins11/fileset-24A446-iphone-fa07057b-symbols.json`
  - 条数：186 函数 / 22 数据 / 1 site
  - SHA-256：`6703e0e23b236acdac740d08c8d8953adcf202cc9b1601a1129f4ce9a5f12af1`
  - 新增：`0xfffffff00b24c47c`（size 112，sha `dbbb6960…`）→ `__ZN11OSMetaClassC2EPKcPKS_jPP4zoneS1_19zone_create_flags_t`
- 旧 fixture 与 `prelink-regression.json` 未改；`trigger-private-build11.sh` 分发私有仓 run `49797408012`（2026-12-16 20:32 CST）并成功（`completed/success`，约 7 分钟）：
  - 预链接结果：`reviewed anchors: 186`、`reviewed data: 22`、`unresolved closure references: 281; stubbed functions: 867`（第十二轮 869，减少 2）；回归策略未放宽且通过。
  - 首次抓取因本机 FluxDown 未运行导致 RPC 连接被拒绝（`fetch-49797408012-attempt1-fluxdown-down.log`）；启动 `fluxdown-desktop.exe`/agent 后重试成功，artifact 已用 FluxDown 下载校验并删除（`build-logs/p0-9c/checkpoint/fetch-49797408012.log`，末尾 `FETCH_VERIFY_DONE`）；CI `loader-header-verify.log` size 93,700,096 B / SHA-256 `5699dbac5e260cb8a2ec9fb05c56899eaa1b10dbce76554a445dbd6378baff6b` / `PlaceImage PASS`。
  - 新内核：`out/firstboot-p09c13-osmetaclass/kernel.macho`（`5699dbac…`）；`verify_checkpoint7_kernel.py` PASS。
  - 槽复核：`0xfffffff0080c7ea8` → `0xfffffff00b239224` = `__ZN11OSMetaClassC2EPKcPKS_jPP4zoneS1_19zone_create_flags_t`（不再指向 `_unixnu_fileset_unmapped`）。
- 第十三轮候选打包：`diagnostics/p09c/pack_checkpoint13.py`（WSL 退出码 0）
  - 候选：`out/p09c13-ahndpoll/vendor_boot-chenfeng-p09c13-osmetaclass-fix.img`，100,663,296 B，SHA-256 `ecdeb0916367143e76d1d286cb186e7e1340a1463f3c9413cdc350499a1125c9`
  - manifest：`out/p09c13-ahndpoll/manifest.json`，SHA-256 `8250c3c5380182d1e725bf724e01f75152fae39c96a1ac9aa77ef8a88e707aa4`
  - 载荷：kernel `5699dbac…`、ADT `6548e92b…`（保留 AAPL,phandle 与 crypto-hash-method）、trustcache `d716524c…`、toml `e7bb96c7…`；ramdisk 29,472,952 B、fsck PASS、96 块回放 `chunks=96 failures=0`、独立解码一致；原 4 组门禁 `NO_SLOT/NO_SLOT/INVALID_BUNDLE/ACCEPT`；新 ADT 配对门禁 `INVALID_BUNDLE/ACCEPT`；vbmeta 保留（签名未验证），`device_tested=false`。旧内核与第七至十二轮产物未覆盖。
- 设备当前仍停在第十二轮 panic 画面，`vendor_boot_a` 为第十二轮候选；未恢复未刷机。若需恢复安卓，仅使用 `scripts/rollback-vendor-boot.py --target stock`；若测试第十三轮，需用户手动进 fastboot，只写 `vendor_boot_a` 刷 `out/p09c13-ahndpoll/vendor_boot-chenfeng-p09c13-osmetaclass-fix.img` 并 `fastboot boot out/Mu-chenfeng-p08-keys.img`。
