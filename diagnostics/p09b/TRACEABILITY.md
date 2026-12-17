# P0-9B 构建可追溯性复核 · 2026-12-15

只读离线检查，未构建内核、未连接或操作手机、未上传文件。复跑命令（工作区根目录，WSL）：

```bash
python3 -B diagnostics/p09b/traceability_check.py
```

本次通过产物：`out/p09b-trace-_exntvzm/`（`report.json` `769bc7d4…`、`tracked-changes.diff`、`chenfeng27-changes.diff`）。脚本 `diagnostics/p09b/traceability_check.py`（`fee18c46…`）。

## 1. 严格身份校验（`check_iphone.py`）

- 原因：旧校验只接受 `kernel` + `kernelcache_sha256`，而当前解析后的 `[kernel.prelink]` 有 6 个字段：`kernel`、`kernelcache_sha256`、`roots`（31 项）、`extra_args`（3 项）、`tool`、`regression_policy`。
- 修复：在 `ios27/check_iphone.py` 显式固定全部 6 个字段（含 31 个 root 条目顺序、3 个参数、工具路径、策略路径、内核路径与 kernelcache 摘要）；缺字段、多字段、任意值变化都报 `kernel identity or prelink settings changed`。
- 正例：独立子进程 + 独立临时输出目录运行 `check_iphone.main()` 返回 0：
  - `unixnu=9e4097e4…`，`planned_patch_count=81`，`strict_profile_passed=true`，`prelink_verified=false`，`kernel_built=false`，`kernelcache_sha256=fa07057b…`。
  - 负例变异 **10 项全部拒绝**：错产品、错 device_class、错 kernelcache 摘要、错工具、错 extra_args、错 roots、错 kernel、错 regression_policy、多余 prelink 字段、缺少 tool。对应单测 `ios27/test_strict_identity.py`。
- 独立的 `build-logs/.../hardware.dtb`（`60e73441…`）与 `resolved.config`（`119dda5b…`）与旧参考逐字节一致。

## 2. ADT / 内存审计基线（`check_adt_memory.py`、`check_sm8635.py`）

- 原因 1：`check_sm8635.py` 在模块导入时缓存 `repo` 路径和 `unixnu` 模块；`check_iphone.main()` 在已删除的临时 CLI 树中重复运行会继续引用旧临时路径。修复：新增 `bind_repo(path)`，每次 `main()` 清理 `sys.path` 旧条目与 `sys.modules["unixnu*"]` 并从指定 `repo_root` 重新加载；同进程连续调用 `check_iphone.main()` 两次均通过。
- 原因 2：`check_adt_memory.audit()` 拿旧参考报告 `report.json` 的 `unixnu=89ce9fe0…` 对比当前 fork `9e4097e4…`，报 `source revision changed`。
- 复核：`89ce9fe0..9e4097e4` 唯一提交是 `9e4097e PRIVATE MIRROR ONLY`，只改 `.github/workflows/macos.yml`（11 行私有镜像上传步骤），对身份/DTB/配置无影响；`hardware.dtb` 与旧参考逐字节一致；补丁计划 81 项（旧报告 80 项，差异来自板仓后续提交的板级补丁序列）。
- 处理：保留旧基线为 `report-89ce9fe0.json`（`6cf2223e…`）与 `adt-memory-89ce9fe0.json`（`71e18c36…`），将正式 `report.json` 更新为本次严格复核结果（`4ca04970…`，`unixnu=9e4097e4…`、`planned_patch_count=81`）；`check_adt_memory.main()` 改用严格 `validate`（旧名字 `diagnostic_identity` 仅保留为别名，不再做字段投影）。
- 新审计结果 `adt-memory.json`（`4455c952…`）：`strict_profile_passed=true`、`boot_ready=false`、`baseline_adt_generated=true`、`memory_nodes=["memory@8c0000000"]`、`current_patch_count=81`、`previous_patch_count=81`、`reference_unixnu=9e4097e4…`；旧 `adt-memory` 的 80→81 与 `strict_profile_passed=false` 保留在旧文件对照。`boot_ready=false`、`prelink_verified=false`、`kernel_built=false` 不变。

## 3. 预链接策略、工具来源与 CI 日志核对

- `derive_prelink_policy.py` 解析已收紧：地址必须是完整 64 位十六进制（拒绝 `0xZZ`、`0x`、17 位、非十六进制）；站点计数必须是 1..0xffffffff（拒绝 `0`、负数、溢出、`+1`）；`native_original_branches` 头必须存在且唯一，声明数量必须等于实际 `branch` 行数；重复站点、未知行、重复头均拒绝。对应反例测试已加入 `test_derive_prelink_policy.py`（含策略比较 required 分支列表变化反例）。
- CI 样本 `build-logs/ci-private/artifacts/unixnu-chenfeng27-logs-1/prelink.log`（前 8 KiB 与整文件摘要见报告）：`record: 1537 sites, 0 branches, 21 missing owners, 28 stubbed owners`，`policy matches the record`（退出码 0）。
- `check_ci_identity.py` 新增绑定：板级 `tool == scripts/prelink-logged.py`、`regression_policy == kits/chenfeng27/prelink-regression.json`，profile `roots`/`extra_args` 与钉住值一致，策略文件存在且与 `package/prelink-regression.json` 相同，工具源码存在；输出新增工具/策略 SHA-256。历史 CI 日志按预期仍返回 1（`log_matches_target=false`、`policy_matches=true`、`prelink_verified=false`），`ci-identity.json`（`da69db16…`）已记录。
- 工具/策略摘要：`prelink-logged.py` `4e5d593f96d85943d180cb46e4e7f46b97add7e08535000839ff1b48f5b6ed30`；`prelink-regression.json` `a927a20ddd64e964160b1dfaddd00465f44709353a2fd3da2e3a38163f5c97b4`。

## 4. Mach-O 文件集解析（`check_fileset.py` / `check_loader_header.py` / 板仓 `prelink-logged.py`）

- `check_fileset.entries`：读取 `LC_FILESET_ENTRY` 的 `+24` 前先要求命令长度 ≥ 32；命令大小须 8 字节对齐；标识名偏移须在 `[32, n)`；NUL 限定在命令范围内；UTF-8 严格解码；拒绝重复/空标识。
- `check_loader_header.member_info`：命令区/短命令/截短 `LC_FILESET_ENTRY`、`LC_UNIXTHREAD`（固定 288 字节且 flavor/count 为 6/68）、`LC_SEGMENT_64`（≥72 字节）不再抛 `struct.error`；拒绝重复/缺失 `com.apple.kernel`、重复 `LC_UNIXTHREAD`、越界成员偏移、坏名称；异常统一为明确 `ValueError`。
- 板仓 `scripts/prelink-logged.py` 同步：8 字节对齐、固定头 ≥32、名称偏移/终止符/UTF-8/重复条目检查，且扫描完所有 fileset 条目（首个匹配后不再提前 `break`）。
- 对应反例测试 `ios27/test_loader_parsers.py`：短命令、短 fileset 条目不会跨到下一条命令读取、越界/错误偏移、无终止符、非法 UTF-8、重复/缺失成员、错误成员偏移、截短线程/段命令、未对齐大小。

## 5. 本轮实跑结果

| 检查 | 结果 |
|---|---|
| `ios27` 单元测试 | **58 项全部通过**（原 34 + 新增 24；`Ran 58 tests ... OK`） |
| 严格身份正例 / 10 项负例 | 通过 / 全部拒绝 |
| 同进程连续两次 `check_iphone.main()` | 两次均成功（临时 CLI 路径缓存已修复） |
| ADT 内存审计 `check_adt_memory.py` | 退出 0，`strict_profile_passed=true`、`boot_ready=false`、81 补丁 |
| `derive_prelink_policy.py` CI 样本 | 退出 0，策略匹配 |
| `check_ci_identity.py` 历史日志 | 退出 1（符合预期），`policy_matches=true` |
| P0-9B.1 布局报告 | `out/p09b-layout-bc5lbhof/report.json`（`1e94c3a9…`），`OFFLINE_EXAMPLE_FITS_RUNTIME_UNVERIFIED` |

## 6. 实际版本与工具链（本次报告快照）

- 主仓 `HEAD=b92690bc35ca390252ffec057fb2a9ca71c47996`（未提交工作树差异见 `out/p09b-trace-_exntvzm/tracked-changes.diff` `60bcc953…`；共 43 个修改的跟踪文件、20 个未忽略未跟踪文件/目录，包含本轮及前轮代码修改，`build-logs/push/final3.log` 为本轮前已有修改）。
- `device-repos/UniXNU-chenfeng27`：`a108e04d…`，本地修改 `scripts/prelink-logged.py`（差异 `chenfeng27-changes.diff` `e06deef8…`）；`UniXNU-sm8635-common` `d7b53b92…` 干净；`UniXNU-chenfeng27-probe` `f8f3ade4…` 干净。
- 外部 WSL 源：`~/UniXNU-fork` `9e4097e4e5b88fae1b818a27cfa5014da3ae4699`（干净）；`~/UniXNU` `ac309948…`（1 项脏）；`~/chenfeng-local/ios27/xnu` `ac9718fb1af618d5ce8678d0dc6e8a58f252216f`（干净）；`~/mu-silicium` `f00902f7…`（9 项脏，保持现场）。
- 工具链：Python 3.14.4；GCC/G++ 15.2.0（Ubuntu 15.2.0-16ubuntu1）；Clang 21.1.8（Ubuntu）；GNU bash 5.3.9；git 2.53.0；dtc 1.7.2。未运行 Apple 内核工具链，未构建内核。

## 7. 最小交接清单（45 项，完整 SHA-256 见报告 `handoff_manifest`）

包含：`chenfeng-m1/NativeUfs/UfsAccessFlags.h`（新头文件）与 NativeUfs 相关修改/测试（含 `RootCommandsArm64.cpp`、`run_linux_regression.py` 及 QEMU 两个入口）；`ios27/` 本轮身份、ADT、预链接、Mach-O 解析、刷新工具及新增测试；`diagnostics/p08` 的 60801 复现入口与 `host_replay.c`；`diagnostics/p09a/{check.py,gate.c,REPORT.md}`；`diagnostics/p09b/{pack.py,REPORT.md,layout_check.py,layout_host.c,LAYOUT.md,traceability_check.py,rollback_sim.py,ROLLBACK.md,QEMU-REGRESSION.md,preflight_p09c.py,PREFLIGHT-P09C.md}`；`scripts/rollback-vendor-boot.py`；以及独立板仓的 `scripts/prelink-logged.py`。`diagnostics/p09a/*`、`diagnostics/p09b/*`、`UfsAccessFlags.h`、`scripts/rollback-vendor-boot.py`、`run_linux_regression.py` 当前仍是未跟踪文件，复制到其他工作区时不能只拷 `git diff`。

## 8. 仍未证明 / 边界

- `prelink_verified=false`、`kernel_built=false`、`boot_ready=false`：本检查只核对本地身份、策略、解析与基线一致性，没有重新触发 macOS CI、没有取得新的目标内核产物，也没有证明目标预链接已通过。
- 旧 8 GiB 模型 16 KiB 越界反例仍保留；候选 256 MiB 布局仅证明在给定 MR3 描述符假设下可放下，运行时固件分配和保留区未验证。
- P0-9C 真机操作保持暂停；下一步为离线单槽回退模拟，需用户重新明确授权后才可查看或操作手机。
