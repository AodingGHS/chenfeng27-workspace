# P0-9C 第十轮真机结果与第十一轮 /chosen ADT 修复候选（2026-12-16）

## 1. 第十轮真机

- 用户回复“好了”确认手动进入 fastboot 后执行（`C:\Users\25092\AppData\Local\Temp\opencode\device10_test.ps1`）：
  - 设备检查：`5a3e2d70 fastboot`、`product: chenfeng`、`current-slot: a`、`is-userspace: no`、`partition-size:vendor_boot_a: 0x6000000`
  - 候选：`out/p09c10-qz19im4d/vendor_boot-chenfeng-p09c10-kalloc-fix.img`，SHA-256 `5333582f4dfc97301c11515fb410aef554d74010fcd5eaccdb99edf6c6ca3055`
  - 仅写 `vendor_boot_a`：`Sending 'vendor_boot_a' OKAY`、`Writing 'vendor_boot_a' OKAY`，退出码 0
  - 临时引导 `out/Mu-chenfeng-p08-keys.img`（`fa1cea74…`）：`Sending 'boot.img' OKAY`、`Booting OKAY`，退出码 0
  - 日志：`build-logs/p0-9c/device-checkpoint10-20261216-065332.log`
- 照片（`opencode.db` 消息 `msg_27bea8ec20016DlHPLmoBxlJNX`，提取到 `C:\Users\25092\AppData\Local\Temp\opencode\photos10\p10_0.jpg`、`p10_1.jpg`，旋转 90° 顺时针为 `p10_*_cw.png`）：
  - 启动推进到新阶段：
    - `corecrypto_kext_start completed successfully`、全部 FIPS POST PASSED（60 ms）
    - `IONVRAM.cpp:...`、`va: creating swapout/swapfile/GC thread`、`lockdown_mode: lockdown mode in nvram is off`
    - `Darwin Image4 Extension Version 7.0.8: Thu Aug 13 21:25:47 PDT 2026; root:AppleImage4-374-14049/AppleImage4/RELEASE_ARM64_T8140`
    - `calling mpo_policy_init for AppleImage4`
    - `Security policy loaded: AppleImage4 hooks (AppleImage4)`
    - `AppleImage4: no legacy blob present`
    - `AppleImage4: magazine[mdmg|ctx|dwd|ibt|ciab|cign|csm|dma|cge|clcr|clat]: failed to read nonce slot data: 2`（多条）
  - **不再出现 `P9C UNMAPPED` / 预链接桩 panic**；kalloc_type_impl_external pin 生效。
  - 随后为真实内核 panic（panic 行同样被视频控制台逐字符重复显示）：`panic(cpu 0 caller 0xfffffff00bb88ff...): panic: non-sensical crypto hash method: `（`%s` 为空，第二行仅剩 `d:`，即 `method:` 的回绕尾部）。
- 根因定位：在 AppleImage4 组件（`__TEXT_EXEC`）中定位到 `crypto-hash-method` 字符串及其引用（字符串 VA `0xfffffff007532f38`，panic 格式串 VA `0xfffffff007532f59`）。代码 `0x8fe3cd4` 从传入节点读取 `crypto-hash-method`，用 16 字节 `0xAA` 初始化缓冲，依次比较 `"sha1"`（4 字节）和 `"sha2-384"`（8 字节）；两者都不匹配时调用 panic 输出 `panic: non-sensical crypto hash method: %s`。同函数还读取可选布尔属性 `use-ddi-secure-boot`、`allow-ecid-mismatch`、`uses-avp-root-ca`（缺失时按 false 跳过）。
- 我们的自定义 ADT `/chosen` 缺少 `crypto-hash-method`，而 UniXNU 的 iPadOS 27.0.1-24A446 profile 明确带有 `["adt"."chosen"."string"] "crypto-hash-method" = "sha2-384"`（`docs/zh/porting/device-tree.md` 也列为 `/chosen` 标准属性）；因此 AppleImage4 比较失败并 panic。`osenvironment` 缺失时 XNU 按非 diagnostics/device-recovery 处理，本次不需要。

## 2. 第十一轮修复：ADT `/chosen` 补 `crypto-hash-method = "sha2-384"`

- 新脚本：`diagnostics/p09c/patch_adt_chosen_crypto_hash.py`（SHA-256 `d4d38a3cc2d666a9047a6d489d86fcaa771d87fd9083c2a1759bfcb0dc217adf`）
  - 输入：第八轮 ADT `out/p09c8-fix/kernel.macho.adt`（`5acce87a…`，10,644 B，已含 `AAPL,phandle`）
  - 输出：`out/p09c11-fix/kernel.macho.adt`（`6548e92b3ccf63d1eb98669b31e9c7240ae59584f327fc3aafc7ce5466049ce5`，10,692 B）
  - 只在 `/chosen` 属性列表末尾插入 `crypto-hash-method = "sha2-384\0"`（36+12=48 B 属性记录）；其余字节/属性/节点/种子/TrustCache 槽位不变；复核 `/chosen crypto-hash-method = b'sha2-384\0'`、`/arm-io/intc AAPL,phandle = 0x1`。
- 内核保持第十轮已验证的 `out/firstboot-p09c10-kalloc/kernel.macho`（`6612d3978ee0d4c95ccbcb92ada12b193e03a5c0acde57706af67bb50b672b47`，run `49641077319`，182 anchors，stubbed 874）；无需重新远程构建。
- 第十一轮候选：`diagnostics/p09c/pack_checkpoint11.py` 从 P0-9B 候选替换 kernel/ADT 重打包，WSL 退出码 0：
  - 镜像：`out/p09c11-rze_gd_j/vendor_boot-chenfeng-p09c11-chosen-fix.img`，100,663,296 B，SHA-256 `2f44323c2fe5657fe032b27339d4f95f9f178c6f3d59e2a1373b48109172dbed`
  - manifest：`out/p09c11-rze_gd_j/manifest.json`，SHA-256 `8e8162b88cda0a2e8aac912b06e860d913b00508224f2055d8f91fb7c1fc5be9`
  - 载荷：kernel `6612d397…`、ADT `6548e92b…`、trustcache `d716524c…`、toml `e7bb96c7…`；ramdisk 29,472,928 B、fsck PASS、96 块回放 `chunks=96 failures=0`、独立解码一致；原 4 组门禁 `NO_SLOT/NO_SLOT/INVALID_BUNDLE/ACCEPT`；新 ADT 配对门禁 `INVALID_BUNDLE/ACCEPT`；vbmeta 保留（签名未验证），`device_tested=false`。

## 3. 当前设备状态

- 设备当前停留在第十轮 panic 画面，`vendor_boot_a` 为第十轮候选 `5333582f…`；本轮未执行恢复或刷机。若需恢复安卓，仅使用 `scripts/rollback-vendor-boot.py --target stock`；若继续测试第十一轮，需用户明确确认并手动进入 fastboot，只写 `vendor_boot_a` 刷 `out/p09c11-rze_gd_j/vendor_boot-chenfeng-p09c11-chosen-fix.img` 并 `fastboot boot out/Mu-chenfeng-p08-keys.img`。
