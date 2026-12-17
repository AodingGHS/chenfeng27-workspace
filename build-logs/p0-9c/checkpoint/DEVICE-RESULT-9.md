# P0-9C 第九轮真机结果（IOLockAlloc pin）与恢复安卓（2026-12-16）

## 1. 第九轮真机

- 用户回复“好了”确认手动进入 fastboot 后执行（脚本 `C:\Users\25092\AppData\Local\Temp\opencode\device9_test.ps1`）：
  - 设备检查：`5a3e2d70 fastboot`、`product: chenfeng`、`current-slot: a`、`is-userspace: no`、`partition-size:vendor_boot_a: 0x6000000`
  - 候选：`out/p09c9-4pueajzx/vendor_boot-chenfeng-p09c9-iolock-fix.img`，SHA-256 `9aa2f337805a927b22362e6d60ac970235b64552699650dc76fda29f6352e4cf`
  - 只写 `vendor_boot_a`：`Sending 'vendor_boot_a' OKAY`、`Writing 'vendor_boot_a' OKAY`，退出码 0
  - 临时引导：`out/Mu-chenfeng-p08-keys.img`（`fa1cea74…`），`Sending 'boot.img' OKAY`、`Booting OKAY`，退出码 0
  - 日志：`build-logs/p0-9c/device-checkpoint9-20261216-042729.log`
- 照片（`opencode.db` 用户消息 `msg_27b657c47001svfgd7O7QC5rCL`，提取到 `C:\Users\25092\AppData\Local\Temp\opencode\photos9\p9_0.jpg`、`p9_1.jpg`，旋转 90° 顺时针后为 `p9_*_cw.png`）：
  - 日志继续推进：`corecrypto_kext_start completed successfully`、全部 FIPS POST PASSED、`Boot Stage 2 version:`、IONVRAM、swapfile 线程、`lockdown_mode: lockdown mode in nvram is off`
  - 新增：`Darwin Image4 Extension Version 7.0.8: Thu Aug 13 21:25:47 PDT 2026; root:AppleImage4-374-14049/AppleImage4/RELEASE_ARM64...`、`calling mpo_policy_init for AppleImage4`、`Security policy loaded: AppleImage4 hooks (AppleImage4)`
  - 随后 `P9C UNMAPPED`：
    - `R0 ffff`、`R1 fff0`、`R2 08fe`、`R3 3204` → 返回地址 `0xfffffff008fe3204`
    - `X0 fffffff0 08074c00`（`0xfffffff008074c00`，AppleImage4 `__DATA_CONST` 的 kalloc_type_view）、`X1 00000000 00000004`（flags=4）
    - 调用点 `0xfffffff008fe3200` → 组件 `__auth_stubs` 桩 `0xfffffff008ff9b68` → 导入槽 `0xfffffff008074e70`
  - 槽解析：候选槽值 `0x8011000004405a14` → `_unixnu_fileset_unmapped`；原厂 24A446 槽值 `0x8011000003bcbef4` → 目标 `0xfffffff00abcfef4`（`com.apple.kernel` `__TEXT_EXEC`，函数起点 0xabcfef4，大小 0xa0=160 B，SHA-256 `3e56b85ac9fd62d14512de61336809c88d58adad97487d6ed5bccc174a318518`）。
  - 目标函数为 `kalloc_type_impl_external`（`osfmk/kern/kalloc.h:1809`，两参数 `(ktv, flags)`）：常量 `w9=0x000d1000`，检查 `[x0]` 的 `ktv->kt_zv` zone，读取 TPIDR_EL1+432 的 per-CPU zone-ready 状态并快路径调用 `kalloc_type_impl_internal`（0xfffffff00ac43174）；否则按 `[x0,#40]` 的 kt_flags/kt_size 选择 zone 并调用 fallback 0xfffffff00abcf938。原生对应 `_kalloc_type_impl_external`/`_kalloc_type_impl`（`0xfffffff00ab7cb08`）。该目标在 `prelink.log` 中对 `AppleImage4` 与 `AppleMobileFileIntegrity` 均为 stubbed。

## 2. 第十轮修复与构建

- 新增第 182 条 reviewed pin：
  - 新 fixture：`build-logs/p0-9c/checkpoint/iphone-pins9/fileset-24A446-iphone-fa07057b-symbols.json`
  - 条数：182 函数 / 22 数据 / 1 site
  - SHA-256：`c2ec7de813376f66665234fb36af7ca3cf67c507aa3df09f64025ee1e640f1fa`
  - 条目：`0xfffffff00abcfef4`（size 160，sha `3e56b85a…`）→ `_kalloc_type_impl_external`
- 旧 fixture（180/181 条）与 `prelink-regression.json` 策略未改；新 fixture 由 `trigger-private-build9.sh` 通过 pre_build 注入。
- 私有仓 run `49641077319` 于 2026-12-16 04:34 CST 触发；attempt 1 因 GitHub hosted macOS runner 容量不足排队约 15 分钟后取消（日志 `fetch-49641077319-attempt1-capacity.log`）；`retry-private-build9-flux.sh` 等待 30 分钟后重跑 attempt 2，于 05:31:42 CST 成功（`completed/success`）。
  - 预链接结果：`reviewed anchors: 182`、`reviewed data: 22`、`unresolved closure references: 281; stubbed functions: 874`（第九轮 876，减少 2）；回归策略未放宽且通过。
  - artifact 已通过 FluxDown 下载校验并删除（`build-logs/p0-9c/checkpoint/fetch-49641077319.log`，末尾 `FETCH_VERIFY_DONE`）；CI `loader-header-verify.log`：size 93,700,096 B、SHA-256 `6612d3978ee0d4c95ccbcb92ada12b193e03a5c0acde57706af67bb50b672b47`、`PlaceImage PASS`。
  - 新内核：`out/firstboot-p09c10-kalloc/kernel.macho`（`6612d397…`）；`verify_checkpoint7_kernel.py` PASS。
  - 二进制复核：导入槽 `0xfffffff008074e70` 原始值 `088bb70300001180`，目标 = 基址 `0xfffffff007004000` + `0x03b78b08` = `0xfffffff00ab7cb08`，即新内核 `_kalloc_type_impl_external`/`_kalloc_type_impl`（不再是 `_unixnu_fileset_unmapped`）。
- 第十轮候选打包：`diagnostics/p09c/pack_checkpoint10.py`（WSL 退出码 0）
  - 候选：`out/p09c10-qz19im4d/vendor_boot-chenfeng-p09c10-kalloc-fix.img`，100,663,296 B，SHA-256 `5333582f4dfc97301c11515fb410aef554d74010fcd5eaccdb99edf6c6ca3055`
  - manifest：`out/p09c10-qz19im4d/manifest.json`，SHA-256 `08207e1ca6c7bf6c96f50ec435cac63115964e65f1f03d4d2fada7a0829baaaa`
  - 载荷：kernel `6612d397…`、ADT `5acce87a…`（AAPL,phandle 修复保留）、trustcache `d716524c…`、toml `e7bb96c7…`；ramdisk 29,472,912 B、fsck PASS、96 块回放 `chunks=96 failures=0`、独立解码一致；原 4 组门禁 `NO_SLOT/NO_SLOT/INVALID_BUNDLE/ACCEPT`；新 ADT 配对门禁 `INVALID_BUNDLE/ACCEPT`；vbmeta 保留（签名未验证），`device_tested=false`。旧内核与第七/八/九轮产物未覆盖。

## 3. 用户指示恢复安卓

- 用户指示“恢复安卓吧，又失败了”；确认设备在 fastboot 后仅用单槽回退：
  - `python scripts/rollback-vendor-boot.py --target stock --serial 5a3e2d70 --commit --log build-logs/p0-9c/rollback-stock-20261216-045158.log`，退出码 0
  - `product: chenfeng`、`current-slot: a`、`is-userspace: no`、`partition-size:vendor_boot_a: 0x6000000`
  - 写入原厂 `C:\cf\restore\vendor_boot-stock.img`（SHA-256 `0bf4a80a28ee09168bcc5b99d56c07d0372dd6e2a1167b55f88a4950acecfdab`，100,663,296 B）：`Sending 'vendor_boot_a' OKAY`、`Writing 'vendor_boot_a' OKAY`
  - 只写 `vendor_boot_a`，未写 B 槽、`misc`、`metadata`、`userdata`，未使用旧 restore 脚本
  - `fastboot -s 5a3e2d70 reboot`：`Rebooting OKAY`，退出码 0；日志 `build-logs/p0-9c/rollback-stock-20261216-045158-reboot.log`
- 设备已恢复原厂并重启；第十轮候选 `out/p09c10-qz19im4d/vendor_boot-chenfeng-p09c10-kalloc-fix.img`（`5333582f…`）已完成打包，按“待定”处理，不自动刷机。后续上机需用户明确确认并手动进入 fastboot，只写 `vendor_boot_a` 并临时引导 `out/Mu-chenfeng-p08-keys.img`；回退仍仅用 `scripts/rollback-vendor-boot.py --target stock`。
