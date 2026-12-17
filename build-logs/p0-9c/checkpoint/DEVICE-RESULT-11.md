# P0-9C 第十一轮真机结果与恢复安卓（2026-12-16）

## 1. 第十一轮真机

- 用户回复“继续”并已在 fastboot 后执行（`C:\Users\25092\AppData\Local\Temp\opencode\device11_test.ps1`）：
  - 设备检查：`5a3e2d70 fastboot`、`product: chenfeng`、`current-slot: a`、`is-userspace: no`、`partition-size:vendor_boot_a: 0x6000000`
  - 候选：`out/p09c11-rze_gd_j/vendor_boot-chenfeng-p09c11-chosen-fix.img`，SHA-256 `2f44323c2fe5657fe032b27339d4f95f9f178c6f3d59e2a1373b48109172dbed`
  - 仅写 `vendor_boot_a`：`Sending 'vendor_boot_a' OKAY`、`Writing 'vendor_boot_a' OKAY`，退出码 0
  - 临时引导：`out/Mu-chenfeng-p08-keys.img`（`fa1cea74…`），`Sending 'boot.img' OKAY`、`Booting OKAY`，退出码 0
  - 日志：`build-logs/p0-9c/device-checkpoint11-20261216-070609.log`
- 照片（`opencode.db` 消息 `msg_27bf6ff34001mBtNIzXVYbAyLJ`，提取到 `C:\Users\25092\AppData\Local\Temp\opencode\photos11\p11_0.jpg`、`p11_1.jpg`；两张均为竖屏正立 1500×2000，无需旋转）：
  - `/chosen crypto-hash-method` 修复生效：不再出现 `non-sensical crypto hash method` panic。
  - 日志继续推进：全部 FIPS POST PASSED、IONVRAM、swapfile、`lockdown_mode: lockdown mode in nvram is off`、`Darwin Image4 Extension Version 7.0.8...`、`calling mpo_policy_init for AppleImage4`、`Security policy loaded: AppleImage4 hooks (AppleImage4)`、`AppleImage4: no legacy blob present`、各 `magazine[...]: failed to read nonce slot data: 2`、新增 `AppleImage4: root power domain not yet available: 19`。
  - 随后再次 `P9C UNMAPPED`：
    - `R0 ffff`、`R1 fff0`、`R2 0a31`、`R3 ef24` → 返回地址 `0xfffffff00a31ef24`
    - `X0 00000000 00000001`（`0x1`）、`X1 fffffff0 0b978b18`（`0xfffffff00b978b18`，IOStorageFamily `__DATA` 的 56 字节结构/模板）
    - 调用点 `0xfffffff00a31ef20` → 组件 `__auth_stubs` 桩 `0xfffffff00a324474` → 导入槽 `0xfffffff008319918`
  - 归属：返回地址/调用点位于 `com.apple.iokit.IOStorageFamily` 的 `__TEXT_EXEC`（`0xfffffff00a307fd0..0xfffffff00a324854`），函数起点 `0xfffffff00a31eeac`。
  - 槽解析：候选槽值 `0x8011000004405a14` → `_unixnu_fileset_unmapped`；原厂 24A446 槽值 `0x8011000004246410` → 目标 `0xfffffff00b24a410`（`com.apple.kernel` `__TEXT_EXEC`，函数起点 `0xfffffff00b24a410`，大小 `0x194`=404 B，SHA-256 `deb7aa46ba2109e51745fabe715f11578ede6ce774bc334313fe26c65fe4318d`）。
  - 目标函数身份已确认：`0xfffffff00b24a410` 即 `bdevsw_add`（`bsd/kern/bsd_stubs.c`），使用内联 `lck_mtx_lock_spin(&devsw_lock_list_mtx)`（TPIDR_EL1+1264/448、casa），调用 `bdevsw_isfree`（`0xfffffff00b24a32c`，已自动配对），按零模板 `0xfffffff007e451d8` 比较 56 字节的 `struct bdevsw` 槽位表 `0xfffffff00b718150`，复制参数 x1 的 56 字节 `bdevsw` 并返回索引（-1 表示失败）；原生符号为 `_bdevsw_add`（`0xfffffff00b237560`）。同函数调用的邻接目标：`0xb24a5a4` = `bdevsw_remove`（300 B，SHA `3b33241a…`，原生 `_bdevsw_remove` `0xfffffff00b2376b8`，调用点 `0xa31ef4c`/槽 `0xfffffff008319928`）；`0xb24aa4c` = `cdevsw_add_with_bdev`（312 B，SHA `be01d14d…`，原生 `_cdevsw_add_with_bdev` `0xfffffff00b237ac4`，调用点 `0xa31ef38`/槽 `0xfffffff0083199a8`）。三者均在 `prelink.log` 中对 `IOStorageFamily`（前两者及 cdev 亦对 `apfs`）为 stubbed；`IOStorageFamily` 调用者 `0xfffffff00a31eeac` 对应 IOMediaBSDClient 初始化并注册 bdev/cdev 设备开关（`bdevsw_isfree(-1)` → `bdevsw_add` → `cdevsw_add_with_bdev`）。

## 2. 用户指示恢复安卓

- 用户指示“先恢复安卓吧”；确认设备在 fastboot 后仅执行单槽回退：
  - `python scripts/rollback-vendor-boot.py --target stock --serial 5a3e2d70 --commit --log build-logs/p0-9c/rollback-stock-20261216-071153.log`，退出码 0
  - 检查：`product: chenfeng`、`current-slot: a`、`is-userspace: no`、`partition-size:vendor_boot_a: 0x6000000`
  - 写入原厂 `C:\cf\restore\vendor_boot-stock.img`（SHA-256 `0bf4a80a28ee09168bcc5b99d56c07d0372dd6e2a1167b55f88a4950acecfdab`，100,663,296 B）：`Sending 'vendor_boot_a' OKAY`、`Writing 'vendor_boot_a' OKAY`
  - 只写 `vendor_boot_a`，未写 B 槽、`misc`、`metadata`、`userdata`，未使用旧 restore 脚本
  - `fastboot -s 5a3e2d70 reboot`：`Rebooting OKAY`，退出码 0；日志 `build-logs/p0-9c/rollback-stock-20261216-071153-reboot.log`
- 设备已恢复原厂 `vendor_boot_a` 并重启进入安卓；无新候选生成。

## 3. 第十二轮修复准备（已触发私有构建）

- 在 182 条 fixture 基础上追加 3 条 reviewed pin（共 185 函数/22 数据/1 site）：
  - 新 fixture：`build-logs/p0-9c/checkpoint/iphone-pins10/fileset-24A446-iphone-fa07057b-symbols.json`
  - SHA-256：`6adb61a832c641a546bb04e4ff9bb754901c9598bf6af047eb1766aa76103648`
  - 新增：`0xfffffff00b24a410 → _bdevsw_add`（404 B，`deb7aa46…`）、`0xfffffff00b24a5a4 → _bdevsw_remove`（300 B，`3b33241a…`）、`0xfffffff00b24aa4c → _cdevsw_add_with_bdev`（312 B，`be01d14d…`）
- `trigger-private-build10.sh` 通过 pre_build 注入 fixture（沿用 p09c6 诊断补丁），私有仓 run `49672427465` 于 2026-12-16 07:18 CST 分发并成功（`completed/success`）：
  - 预链接结果：`reviewed anchors: 185`、`reviewed data: 22`、`unresolved closure references: 281; stubbed functions: 869`（第十轮 874，减少 5）；回归策略未放宽且通过。
  - artifact 已用 FluxDown 下载校验并删除（`build-logs/p0-9c/checkpoint/fetch-49672427465.log`，末尾 `FETCH_VERIFY_DONE`）；CI `loader-header-verify.log` size 93,700,096 B / SHA-256 `3166f5ce64db34bf0e620fa6f1aac2ff544ae8f2225be922d4e15c975067fb8c` / `PlaceImage PASS`。
  - 新内核：`out/firstboot-p09c12-bdev/kernel.macho`（`3166f5ce…`）；`verify_checkpoint7_kernel.py` PASS。
  - 槽复核：`0xfffffff008319918` → `0xfffffff00b237560` (`_bdevsw_add`)；`0xfffffff008319928` → `0xfffffff00b2376b8` (`_bdevsw_remove`)；`0xfffffff0083199a8` → `0xfffffff00b237ac4` (`_cdevsw_add_with_bdev`)，均不再指向 `_unixnu_fileset_unmapped`。
- 第十二轮候选打包：`diagnostics/p09c/pack_checkpoint12.py`（WSL 退出码 0）
  - 候选：`out/p09c12-jd5fe1bs/vendor_boot-chenfeng-p09c12-bdev-fix.img`，100,663,296 B，SHA-256 `f4b86cb42aa9f826aeee55d10eb58b7a19b8f7ace1d4b8e3623dd3248e479d2d`
  - manifest：`out/p09c12-jd5fe1bs/manifest.json`，SHA-256 `105bb195e52f5ba8c1680a969c1861cbebc7f00aedb02b97e1d769f4017e8476`
  - 载荷：kernel `3166f5ce…`、ADT `6548e92b…`（保留 AAPL,phandle 与 crypto-hash-method）、trustcache `d716524c…`、toml `e7bb96c7…`；ramdisk 29,472,944 B、fsck PASS、96 块回放 `chunks=96 failures=0`、独立解码一致；原 4 组门禁 `NO_SLOT/NO_SLOT/INVALID_BUNDLE/ACCEPT`；新 ADT 配对门禁 `INVALID_BUNDLE/ACCEPT`；vbmeta 保留（签名未验证），`device_tested=false`。旧内核与第七至十一轮产物未覆盖。
