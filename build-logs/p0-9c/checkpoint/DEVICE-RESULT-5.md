# P0-9C 第五轮诊断内核真机结果（2026-12-15，已授权）

## 1. 输入与执行

- 设备：`5a3e2d70`（fastboot），`product=chenfeng`、`current-slot=a`、`is-userspace=no`。
- 第五轮候选：`out/p09c5-i47dw0mb/vendor_boot-chenfeng-p09c5-checkpoint.img`（100,663,296 B，SHA-256 `ca5f187864703ecc01de5d3071585da248c927deb77537a03a8ee771ac3d778e`）。
- 第五轮内核：`out/firstboot-p09c5-checkpoint/kernel.macho`（93,700,096 B，SHA-256 `660f2bc76e74b4c62b7e85e127802dd4b829c078e729414958bf6438317c3dea`，CI `PlaceImage` PASS；含 `_p09c_force_text_console`）。
- 临时引导 Mu：`out/Mu-chenfeng-p08-keys.img`（`fa1cea74…`，60801）。
- 日志：`build-logs/p0-9c/device-checkpoint5-20261215-132228.log`
  - 只读核对 `product=chenfeng`、`current-slot=a`、`is-userspace=no`（退出码 0）。
  - `flash vendor_boot_a` 与 `fastboot boot out/Mu-chenfeng-p08-keys.img` 均 `OKAY`，退出码 0。
- artifact 用本机 **FluxDown** 本地 RPC（`127.0.0.1:17800/jsonrpc` 的 `aria2.addUri`）下载：kernel-macho 27,786,325 B 用约 52 秒完成；本地校验匹配，GitHub 私有 artifact 已删除。
- 未恢复原厂 `vendor_boot_a`。

## 2. 屏幕观测（用户照片确认）

- 强制文字控制台生效：屏幕清屏为黑底，出现可读（字符有重影）的 XNU 文本，包含：
  - `... console enabled`（测试行）
  - `...max_displ = 90 mach_kobj_count = 381`
  - `...log_init: Error!! gPanicBase is still not initialized`（两行）
  - `...p_core zlib memory 0x7000`
  - `...erial requested, consistent debug disabled or debug boot ar...` / `...ng over serial`
  - **`panic(cpu 0 caller 0x...): fileset: original component called an unmapped kernel function from 0x... (x0 0x... x1 0x...)`**
  - `unmapped kernel function from ...`
  - `Please go to https://panic.apple.com to report this panic`
- 文本开头/部分字符被前摄挖孔和屏幕圆角遮挡，且强制文字渲染有字符重影，无法从照片读全 `from 0x...` 调用方返回地址。

## 3. 结论

- 强制视频文字控制台成功，XNU 实际执行到 `kernel_bootstrap` 后续并触发 panic。
- panic 字符串来自 `osfmk/kern/debug.c` 的 `unixnu_fileset_unmapped()`：
  - 预链接的原始 kext/组件调用了一个自建内核中缺失的 kernel 函数，XnuPrelink 通过 `unixnu_fileset_unmapped` 占位桩捕获并 panic。
  - 该 panic 的 `__builtin_return_address(0)`（经 ptrauth strip）就是原始组件中的调用点地址；需要完整读出该地址才能映射到具体 kext/符号，然后补实现或调整预链接配对。
- 这是此前“跳入内核后无 -v 输出”的实际根因：内核已经跑起来，但因缺失函数桩 panic；之前没看到是因为 `gc_enabled` 为 FALSE，文字控制台未绘制。

## 4. 第六轮诊断方案（已触发构建）

- 补丁：`build-logs/p0-9c/checkpoint/p09c6-checkpoint.patch`（SHA-256 `3c4f8bd1c9422743f17b3cb299d9069713fe5e6adb34cd99b16f4b53253f9546`）：
  - 在 `unixnu_fileset_unmapped` 中先保存 `ret = __builtin_ptrauth_strip(__builtin_return_address(0), 0)`；
  - 在 panic 前打印 10 个空行和短行：`P9C UNMAPPED`、`R0/R1/R2/R3`（返回地址的四个 16 位十六进制分段）、`X0`、`X1` 的高/低 32 位；短行避开前摄/圆角遮挡，便于完整读取或拍照；
  - 随后仍调用原 panic 文本。
- 远程私有仓库 run `49471303117`；继续使用 FluxDown 本地 API 下载。
