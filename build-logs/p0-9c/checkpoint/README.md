# P0-9C 后续：XNU 入口早期检查点（远程私有仓库诊断构建）· 2026-12-15

## 背景

P0-9C 真机结果：60801 DarwinBoot 已到达 `P8 14 VIDEO / MEMORY`、`P8 15 BEFORE MAP`，完成 `ExitBootServices`，绘制品红块（`DarwinBreadcrumb`）与右下角绿色小块（`DarwinEnter`），随后 `DarwinEnter` 在 `Entry.S` 中关闭 MMU/cache 并 `br x1` 跳转到内核入口。之后无 `-v` 输出、无 panic、无自动重启。

`Entry.S` 确认：跳转时 MMU/cache 关闭，`x0=boot_args PA`，`x1=Address + Kernel.Entry - Kernel.Base`（物理入口）。候选 Mach-O 入口为 `LC_UNIXTHREAD.pc = 0xfffffff00ad82488 = __start`（`_start`），首条指令是 `ARM64_PROLOG`（可能含 `bti c`）。

## 构建方式（已找到并复用）

候选 `170b7605…` 与本次诊断内核均由现有远程私有仓库构建：

- 私有仓库：`AodingGHS/UniXNU-private-build`，head `9e4097e4e5b88fae1b818a27cfa5014da3ae4699`（fork `9e4097e4` + 私有仓 artifact 上传步骤）
- workflow：`macOS build`（`workflow_dispatch`）
- 输入：`device_repository=AodingGHS/UniXNU-chenfeng27`、`device_ref=main`、`defconfig=chenfeng27_defconfig`、`steps=kernel`、`xcode=26.6`
- 历史记录：`scripts/private-prep.sh`、`private-workflow.sh`、`private-watch.sh`、`private-fetch.sh`、`build-logs/private-*.log`、`build-logs/ci-private/`

## 诊断补丁

- 补丁：`p09c-early-checkpoint.patch`，SHA-256 `4d4ba3d5ce0c6d1249118d5afcf1e10d3c3ff43020cd499c5ed957469dd36329`，2308 B。
- 基线：本地 XNU `ac9718fb1af618d5ce8678d0dc6e8a58f252216f` + board.toml 顺序的全部 81 个既有补丁后的 `osfmk/arm64/start.s`；离线 `git apply --check` 通过；宏单独用 `clang -target arm64e-apple-ios27.0 -c` 汇编通过。
- 设计：只在 MMU 关闭阶段向 `boot_args->Video.v_baseAddr` 帧缓冲写 512×64 色条（从 `boot_args` 读取 `Video` 基址/stride/深度，使用 x9–x17 临时寄存器；不改入口寄存器约定）：
  - A（行 64，绿色 `0x0000FF00`）：`start_first_cpu` 第一条指令（在 `_start` 的 `ARM64_PROLOG` 之后，避免破坏 BTI）；
  - B（行 128，黄色 `0x00FFFF00`）：自举页表完成且 `dsb ish` 后、`b common_start` 前；
  - C（行 192，红色 `0x00FF0000`）：`common_start` 中 `PAC_INIT_KEY_STATE` 后、写 `SCTLR_EL1` 开启 MMU 前；
  - D（行 256，白色 `0x00FFFFFF`）：`Lbootstrap_tables_exhausted` 死循环前（防御性页表池耗尽标记）。
- 与既有画面标记不冲突：品红块为 DarwinBoot 绘制（行 0–63），右下角绿色小方块为 DarwinEnter 绘制；新增色条位于左侧宽 512 像素的第 64/128/192/256 行起。

## 远程构建结果（run 49455831110）

通过 `trigger-private-build.sh` 在私有仓库用 workflow 的 `pre_build` 输入在 runner 的 device checkout 中临时写入 `patches/xnu/zzzz-p09c-early-checkpoint.patch` 并追加到 `patches/xnu/series`；没有推送本地提交或修改公共仓库。

- run：`49455831110`，状态 `completed / success`（2026-12-15 11:33–11:40 CST 启动并完成）
- URL：https://github.com/AodingGHS/UniXNU-private-build/actions/runs/49455831110
- 分发日志：`private-dispatch.log`；抓取/校验日志：`fetch-49455831110.log`；本地保持的 CI 日志：`ci-49455831110/artifacts/unixnu-chenfeng27-logs-1/`
- 诊断内核：`out/firstboot-p09c-checkpoint/kernel.macho`
  - 大小 93,683,712 B（与原候选相同），SHA-256 `5cae108970c411595d83503ea53e5bc04dc9d95bcd47e2fad705ddb1641e1899`
  - CI `loader-header-verify.log`：size/sha256 与本地一致，`PlaceImage full-path check` PASS
  - 原始 `out/firstboot/kernel.macho` 保持 `170b7605cc7b96889707363df0a7f98b1a9a781312a76ca6410d30596cccc8b5` 未覆盖
- 离线标记校验（`diagnostics/p09c/verify_checkpoint_kernel.py` PASS）：
  - A：VA `0xfffffff00ad8405c`（`_start_first_cpu`），文件偏移 `0x3d8005c`
  - D：VA `0xfffffff00ad842e4`，文件偏移 `0x3d802e4`
  - B：VA `0xfffffff00ad84344`，文件偏移 `0x3d80344`
  - C：VA `0xfffffff00ad84510`，文件偏移 `0x3d80510`
  - `common_start` = `0xfffffff00ad843a0`；内核同时包含自建 `Darwin Kernel Version 25.5.0`（偏移 `0x1b8cc5`）与原厂 24A446 banner（偏移 `0x404ad`）
- GitHub 私有 artifact（`16840518480`、`16840168510`）已在下载校验后删除；`fetch-49455831110.log` 末尾为 `FETCH_VERIFY_DONE`。

## 独立诊断候选 vendor_boot

由 `diagnostics/p09c/pack_checkpoint.py` 从已验证 P0-9B 候选出发、只替换 `EFI/UniXNU/kernel.macho` 后重新打包（保留原 P0-9B 候选与清单）：

- 输出：`out/p09c-fr43eweq/vendor_boot-chenfeng-p09c-checkpoint.img`
  - 大小 100,663,296 B，SHA-256 `ff7bf9c5cb9eef304fd028b1bd9de04afbf4122ea9bb00b0d319103ffdf56836`
  - 清单：`out/p09c-fr43eweq/manifest.json`，SHA-256 `6e65178793ecad3d08d3543bd4048c06fa3bb32d2b9b4c5a6b831bf77ad78b18`
  - payload：`kernel.macho` `5cae1089…`；`adt` `e2a0a007…`、`trustcache` `d716524c…`、`unixnu.toml` `e7bb96c7…` 与 P0-9B 完全一致
  - 布局：ramdisk 29,471,848 B（< 32 MiB），FAT fsck PASS，96 块回放 `chunks=96 failures=0`，独立解码一致，ADT/TrustCache 4 组配对门禁结果保持 `NO_SLOT/NO_SLOT/INVALID_BUNDLE/ACCEPT`，vbmeta 逐字节保留（签名未验证）
- 未连接或操作手机；`device_tested=false`。

## 判读表（下一次获授权真机）

| 观测 | 结论 |
|---|---|
| 只有品红/绿，无 A/B/C/D | `br x1` 后未执行到 XNU 入口（入口地址/TLB/ICache/BTI/PAC/EL 状态问题） |
| 有 A（绿条），无 B/C/D | 停在 `start_first_cpu` 前半（异常向量/MSR/读取 boot_args/bootstrap 页表建立） |
| 有 A+B（绿+黄），无 C/D | 停在 `common_start` 的 MMU 开启前（TCR/TTBR/MAIR/VBAR/PAC key 初始化） |
| 有 D（白条） | 自举页表池越界保护触发（`native-4k-bootstrap-capacity.patch` 拒绝路径） |
| 有 A+B+C（绿+黄+红），无 `-v` | MMU 开启前后及更晚阶段（`arm_init`/`arm_vm_init`/平台与视频控制台初始化）；需要 MMU 后检查点或检查预链接桩影响 |
| 出现 `-v`/panic | 按文本继续定位 |

## 限制与下一步

- 尚未再次上机；下一轮真机需用户重新明确授权。届时使用上述独立诊断候选（`ff7bf9c5…`）与同一 60801 Mu 镜像 `out/Mu-chenfeng-p08-keys.img`（`fa1cea74…`），只在 `vendor_boot_a` 单槽实验；回退只用 `scripts/rollback-vendor-boot.py --target stock`。
- 未修改原 P0-9B 候选、原内核和任何旧日志；无公共仓库推送、无设备操作。
