# P0-9C 第六轮诊断内核真机结果（2026-12-15，已授权）

## 1. 输入与执行

- 设备：`5a3e2d70`（fastboot），`product=chenfeng`、`current-slot=a`、`is-userspace=no`。
- 第六轮候选：`out/p09c6-6kja_gsw/vendor_boot-chenfeng-p09c6-checkpoint.img`，100,663,296 B，SHA-256 `f194b6857ffba62d31b293e1aa8a6d4354b505c2564b5cd1afdd13c54b4bbed`。
- 第六轮内核：`out/firstboot-p09c6-checkpoint/kernel.macho`，93,700,096 B，SHA-256 `3828691c59a240195bae7faa86b68b8152d30465351b7724e2d855a31ae5aedf`；CI `loader-header-verify.log` 的 size/sha256 与本地一致，`PlaceImage` PASS。
- 第六轮补丁：`build-logs/p0-9c/checkpoint/p09c6-checkpoint.patch`（SHA-256 `3c4f8bd1c9422743f17b3cb299d9069713fe5e6adb34cd99b16f4b53253f9546`），在第五轮强制文字控制台基础上，于 `unixnu_fileset_unmapped()` panic 前输出 10 个空行与短行 `P9C UNMAPPED`、`R0-R3`（返回地址四段 16 位十六进制）、`X0`/`X1` 高/低 32 位。
- 临时引导 Mu：`out/Mu-chenfeng-p08-keys.img`（`fa1cea74…`，60801）。
- 日志：`build-logs/p0-9c/device-checkpoint6-20261215-133757.log`；`flash vendor_boot_a` 与 `fastboot boot out/Mu-chenfeng-p08-keys.img` 均 `OKAY`，退出码 0。
- 远程私有构建 run `49471303117`；artifact 用本机 **FluxDown** 本地 RPC 下载并校验，私有 artifacts 已在验证后删除；未恢复原厂 `vendor_boot_a`（遵循用户“先不恢复，继续下一步”）。

## 2. 真机短行读数（用户照片确认）

```
P9C UNMAPPED
R0 ffff
R1 fff0
R2 0ab0
R3 62a0
X0 ffffffff 87db781b
X1 00000000 00000000
```

- `R0-R3` 按高 16 位到低 16 位拼出 panic 返回地址：`0xfffffff00ab062a0`。
- panic 原因为 `unixnu_fileset_unmapped`（`fileset: original component called an unmapped kernel function ...`），与第五轮一致；本轮首次拿到完整调用返回地址。

## 3. 地址映射与根因

- 调用返回地址 `0xfffffff00ab062a0` 位于原厂 `com.apple.kec.corecrypto` 成员 `__TEXT_EXEC`（member header fileoff `0xdae6c0`，段起点 `0xfffffff00aaa6a40`）；调用点在其前一条 `BL`：`0xfffffff00ab0629c`，所在函数是 `corecrypto_kext_start`。
- 调用点前的 `x0` 指向 corecrypto 字符串 `"corecrypto_kext_start (tracing disabled)\n"`（最终 VMA `0xfffffff007db701b`，corecrypto `__TEXT.__cstring`）。对应原厂 `corecrypto_kext.c:332` 的 `kprintf("corecrypto_kext_start (tracing disabled)\n")`；`X0` 的 `0xffffffff_87db781b` 是带 PAC 的字符串指针值。
- `BL 0xfffffff00ab0629c` 跳到 corecrypto `__auth_stubs` 中的桩 `0xfffffff00ab15780`；该桩加载 `__author_got` 槽位 `0xfffffff0083e31f8`：
  - 原厂 stock slot 编码 `0x80110000043cdc74`，以内核基址 `0xfffffff007004000` 解码目标为 `0xfffffff00b3d1c74`。
  - 最终候选 slot 编码 `0x8011000004405a14`，目标为 `0xfffffff00b409a14 = _unixnu_fileset_unmapped`，因此此处触发 panic。
- 对目标函数做离线复核（先前把候选内核中恰好落在同一数值地址的 `_ccaes_gladman_decrypt_key192` 当作原目标的判断是错误的，候选/原厂布局不同）：
  - 原厂 `0xfffffff00b3d1c74` 函数长 400 字节，SHA-256 `2da0f6307add7975cd660fbc3cc8f1504299ec32c4b984c8bb187f69c4aff0d0`；
  - 函数体访问 `disable_serial_output`/`disable_kprintf_output`、`PE_kputc`，与原生 `_kprintf` 一致；同时内联了 `ml_set_interrupts_enabled_with_debug` 的调试异常 panic 路径（因此函数内可见 `machine_routines_common.c`、`ml_set_interrupts_enabled_with_debug` 与 `"%s: debug exceptions enabled in kernel mode @%s:%d"`），并非候选 `_ccaes_gladman_decrypt_key192`；
  - 原生 `_kprintf` 位于 `0xfffffff00b3a4630`；现有 iPadOS 摘要 fixture 中也把同类 400 字节函数 pin 为 `_kprintf`。
- 根因：**`0xfffffff00b3d1c74`（原厂 `kprintf`）没有被 XnuPrelink 配对到原生 `_kprintf`，被替换成 `unixnu_fileset_unmapped` 桩**；corecrypto 启动第一条日志 `kprintf` 就落入该桩。
- 为什么配对缺失：预链接日志中 `reviewed anchors: 0`。`kits/XnuPrelink/fixtures/fileset-24A446-symbols.json` 只绑定 iPadOS 摘要 `38e6d9fa…`，而本机 iPhone 24A446 摘要是 `fa07057b…`；`fileset_match.reviewed_records()` 要求原件摘要精确匹配，因此没有加载任何 reviewed pin。同时 `package/prelink-regression.json` 把 `com.apple.kec.corecrypto` 的 `0xfffffff00b3d1c74` 列为允许的 stubbed 站点，构建未拒绝，问题被推迟到运行时。

## 4. 第七轮修复（已触发构建）

- 不改 XNU 源码/不覆盖原始内核与历史候选；继续沿用第六轮诊断补丁以便后续仍可看到短行 panic。
- 引入 iPhone `fa07057b…` 专用 reviewed fixture：来源 `MoyuZJ912/UniXNU-aston` commit `b8832d72e731349c948e82f68c8fbdfc9501ae1d` 的 `scripts/fileset-24A446-d94ap-symbols.json`（SHA-256 `377e220a2ab1d7d03265b6049a48dcf0273d6154cf70672e0ea9f7eaa87a07b0`，172 个函数、22 个数据 pin、1 个 site），输入摘要与本地 `fa07057b…` 一致；离线核对全部 172 条原函数字节/SHA 与 native 符号解析通过。
- 在该 fixture 上补 5 条人工复核 pin（共 177 函数、22 数据、1 site，本地文件 `build-logs/p0-9c/checkpoint/iphone-pins/fileset-24A446-iphone-fa07057b-symbols.json`，SHA-256 `e821b6cb29e1f8da9a70147ffdb9a7aeaee3b7cb35ddadd19c799fed907a5f41`）：
  - `0xfffffff00b3d1c74` → `_kprintf`（400 B，上述调用点/字符串/函数体三重证据）；
  - `0xfffffff00abd4dcc` → `_lck_mtx_alloc_init`（112 B，corecrypto 锁构造调用点 `0xaaeafcc`，前一条 `0xaaeaf70` 调用 `lck_grp_alloc_init`）；
  - `0xfffffff00abd59a4` → `_lck_mtx_try_lock`（36 B，调用点 `0xaaeed1c`，CAS 0→thread 快路径）；
  - `0xfffffff00b2b8e54` → `_IOMallocData`（76 B，corecrypto `cc_malloc_clear` 调用点 `0xaab4740`，`cc_memory.c:103`；KHEAP_DATA_PRIVATE view、flags `0x31000`、`_kalloc_ext` + 计数）；
  - `0xfffffff00b2b8f84` → `_IOFreeData`（80 B，`cc_memory.c:112`；同一 view、`_kfree_ext` + 计数）。
- 离线验证（用当前最终内核的 `com.apple.kernel` 成员与 stock 做配对输入校验）：`anchor_reviewed = 177`，177 条原 pin 的 size/SHA 全部匹配，所有 native symbol 均唯一存在；`reviewed_data = 22`；corecrypto 的 11 个 stubbed 目标全部已配对：`_kprintf`、`_lck_mtx_try_lock`、`_lck_mtx_alloc_init`、`__memcpy_chk`、`_read_random`、`_mach_absolute_time`、`_IOMallocData`、`_IOFreeData`、`_PE_parse_boot_argn`、`_pmap_claim_reserved_ppl_page`、`_pmap_free_reserved_ppl_page`。
- 构建方式：`pre_build` 在 runner 内临时注入 `p09c6-checkpoint.patch`（device repo `patches/xnu/series`），并下载、校验上述 d94ap fixture 后写入 runner 的 device repo 脚本数据；由于 `kits/XnuPrelink` 在 pre_build 阶段尚未初始化（是 UniXNU 的 git submodule，build 开始时才 checkout），不能直接写 `kits/XnuPrelink/fixtures`。改为在 `device/scripts/prelink-logged.py` 顶部注入运行时安装逻辑：把随 `device/scripts` 一起复制进 build tree 的 `zzzz-p09c7-fixture.json` 复制到 `STOCK.parent/fixtures/fileset-24A446-iphone-fa07057b-symbols.json`，再导入 stock prelink 工具；不触碰公共仓库。
- 首次尝试 run `49477629771` 在 `Run pre-build steps` 失败：`FileNotFoundError: .../kits/XnuPrelink/fixtures/fileset-24A446-iphone-fa07057b-symbols.json`（子模块尚未初始化）；日志 `private-dispatch7a-failed-preflight.log` / `fetch-49477629771.log`。已在临时目录模拟 device scripts → tree scripts → prelink-logged 启动，验证 fixture 安装后的 SHA-256 为 `e821b6cb…` 且与本地一致。
- run `49477981245`（14:17 CST）通过 pre_build 并成功完成 kernel/prelink 构建，但被回归策略拒绝：`prelink regression: stubbed com.apple.driver.AppleARMPlatform original 0xfffffff00b2e9c6c, 1 sites (allowed 0)`。离线比对记录与策略，发现 177 个 reviewed anchors 改变了传播/参考配对，导致 3 个原先自动配对的函数重新变成 stub（9 个越界站点）：`0xb2e9c6c`（7 个 root）、`0xb415d90`（corecrypto）、`0xb3eadfc`（sandbox）；总站点数由 1537 降到 1199、corecrypto 11 个原 stub 全部配对，但必须关闭这 3 个新 gap，不能放宽策略。
- 识别并新增 3 条人工复核 pin（fixture 增至 180 函数/22 数据/1 site，SHA-256 `37e1c90a51dec7d8310b28e7e6a91ccc1d3bb063e28220714822b5f9f898211b`）：`0xb2e9c6c → __ZN9IOService12nameMatchingEPKcP12OSDictionary`（260 B，调用点参数为 name 字符串 + NULL，函数体 withCString → nameMatching 单键 setObject）、`0xb415d90 → _register_and_init_prng`（616 B，baseline 配对与 entropy_init/entropy_provide/_cc_clear 结构一致）、`0xb3eadfc → _mac_vnop_setxattr`（312 B，uio_addiov/add_fsevent/栈保护调用且与原生 78 字同形）。离线 `anchor_reviewed=180` 全部通过。
- run `49479717870`（2026-12-15 14:29 CST 触发，约 14:37 完成）`completed/success`：`reviewed anchors: 180`（两轮）、`reviewed data: 22`、`unresolved closure references: 281; stubbed functions: 892`，总 allowlist 站点由 1537 降至 1190；离线逐项比对 `prelink-regression.json` 无越界（violations 0），`corecrypto` 已无 stubbed 站点，原 3 个新 gap 全部配对。CI artifact 经 FluxDown 下载校验后已删除（kernel-macho artifact 16851746557、logs artifact 16851037092）。
- 第七轮内核：`out/firstboot-p09c7-fix/kernel.macho`，93,700,096 B，SHA-256 `d1973d02b9ea5cd49ed346f1b96c67fde18abf561904fc8afbb8afd705612a62`；`loader-header-verify.log` 的 size/sha256 与本地一致且 `PlaceImage` PASS；`diagnostics/p09c/verify_checkpoint7_kernel.py` PASS（A/D/B/C/E/F/G 标记在 `__TEXT_EXEC`，`_p09c_fb_bar`/`_p09c_fb_bar2`/`_p09c_force_text_console`/`_unixnu_fileset_unmapped` 符号存在，原 `out/firstboot/kernel.macho` 与 stage1–6 内核 SHA-256 均未改变）。
- 第七轮独立候选（`diagnostics/p09c/pack_checkpoint7.py`，无设备操作）：`out/p09c7-j1joj977/vendor_boot-chenfeng-p09c7-fix.img`，100,663,296 B，SHA-256 `5ff688bd6266c1b08ada406e2b91eadfba73a2f97cb61ecdca7654f40f1e5df6`；清单 `out/p09c7-j1joj977/manifest.json`（SHA-256 `1b469845dec2331480279f953d108c38afd7e065dc749f94d429bac4341b737c`，`diagnostic_checkpoint.private_run=49479717870`、`fixture_sha256=37e1c90a…`）。门禁结果：由 P0-9B 候选仅替换 `kernel.macho`（`d1973d02…`），ADT/TrustCache/unixnu.toml 保持 `e2a0a007…`/`d716524c…`/`e7bb96c7…`；ramdisk 29,473,424 B（<32 MiB），FAT fsck PASS，96 块回放 `chunks=96 failures=0`，独立解码一致，4 组 ADT/TrustCache 配对门禁保持 `NO_SLOT/NO_SLOT/INVALID_BUNDLE/ACCEPT`，`vbmeta` 逐字节保留（签名未验证），`device_tested=false`。（`out/p09c7-30w4muj4/` 是一次仅 manifest 中 `private_run` 记录为旧 run 的未发布草稿，以 `out/p09c7-j1joj977/` 为准。）
- 因用户已指示恢复安卓并“构建完后待定”，第七轮候选仅离线保留，未连接/刷入手机。

## 5. 设备状态与下一步

- 用户随后明确指示“先恢复安卓吧，构建完后待定，我去睡觉了”。手机进入 fastboot 后，只用 `scripts/rollback-vendor-boot.py --target stock --serial 5a3e2d70 --commit --log build-logs/p0-9c/rollback-stock-20261215-141848.log` 恢复原厂 `vendor_boot_a`（`0bf4a80a…`），退出码 0，`Writing 'vendor_boot_a' OKAY`；随后 `fastboot -s 5a3e2d70 reboot` 退出码 0。未写 B 槽、misc、metadata、userdata；未使用旧 restore 脚本。重启后约 23 秒 `adb devices` 未列出设备（可能仍在启动或未开 USB 调试），未再做设备操作。
- 第七轮私有构建/下载仅在线离线进行、不接触手机；遵照“构建完后待定”，不刷入第七轮候选，待用户醒来再决定。
- 预期：`kprintf` 不再触发首条 panic，corecrypto 启动可继续；若后续其它 root 的 stub 被调用，仍由强制文字控制台 + 短行 `P9C UNMAPPED` 捕获地址继续定位。不能提前声称已解决启动。
