# chenfeng27 — iPhone 27.0.1 (24A446) 适配工作区

Xiaomi Civi 4 Pro（chenfeng，SM8635）上原生启动 iPhone 版 iOS 27.0.1 的移植工作区。本仓库只收录
**代码、配置与文档**（供代码审计）；固件二进制、ROM 包、内核缓存与镜像不在其中。

## 关联仓库（都已推送到 GitHub，独立维护）

| 仓库 | 作用 |
|---|---|
| [AodingGHS/UniXNU](https://github.com/AodingGHS/UniXNU) | UniXNU 的 fork（构建系统、macOS 工作流、XnuPrelink kit、OS profile）|
| [AodingGHS/UniXNU-sm8635-common](https://github.com/AodingGHS/UniXNU-sm8635-common) | SM8635 硬件描述（原厂 FDT 衍生）与补丁 |
| [AodingGHS/UniXNU-chenfeng27](https://github.com/AodingGHS/UniXNU-chenfeng27) | 目标板仓库（board.toml、DTS、iPhone OS profile、prelink 策略/工具）|
| [AodingGHS/UniXNU-chenfeng27-probe](https://github.com/AodingGHS/UniXNU-chenfeng27-probe) | 旧 SM8550 诊断替身（对照用）|

## 本仓库目录

| 路径 | 内容 |
|---|---|
| `ios27/` | 离线检查脚本（身份/内存/SM8635/配置选择/策略推导）、固件 pin、BuildManifest |
| `scripts/` | 复现与运维 shell/pwsh 脚本 |
| `*.md` | 交接手册（AI-HANDOFF*.md）、进展（STATUS.md）、各项报告 |
| `chenfeng-handoff/`, `chenfeng-mu/`, `chenfeng-m1/`, `ref-peridotPkg/` | Mu/EFI 固件与参考源码 |
| `twrp-device-tree/` | TWRP 设备树源码 |
| `chenfeng-ufs.patch` | UFS 使能补丁草案 |
| `payload/unixnu.toml` | payload 配置（不含 payload.img 二进制）|
| `build-logs/` | 文本日志（已排除 .img/.macho/.dtb 等二进制）|

## 说明

- 本仓库不含 ROM 包（`chenfeng-ota_full-*.zip`）、`out/` 构建产物、内核缓存（`ios27/inputs/`）与
  手机侧对话转录（`context-from-phone/`），均为二进制或非代码/潜在隐私内容。
- 进展与阻塞的权威记录是 `STATUS.md`；交接上下文见 `AI-HANDOFF.md`（其第 11 节是给下一个会话的指令）。
