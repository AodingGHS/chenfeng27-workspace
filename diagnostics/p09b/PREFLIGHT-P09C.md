# P0-9C 授权前代码与产物预检 · 2026-12-15

**范围：只读离线预检。未连接、查询、重启或刷写手机，未运行真实 fastboot/adb，未上传文件。** P0-9C 真机步骤仍需用户单独明确授权；本文件只记录授权前已核对的事实、可执行清单和残余风险。

## 1. 产物摘要（全部实测匹配）

| 对象 | 路径 | 字节 | SHA-256 |
|---|---|---:|---|
| P0-9B 候选 vendor_boot（将写入 `vendor_boot_a`） | `out/p09b-jk_wxey4/vendor_boot-chenfeng-p09b.img` | 100,663,296 | `d3d13fe632feccaa636abf757cf17bebfbd349319d6c1e36f48b4adafe7ebf66` |
| P0-8 60801 Mu UEFI（临时 `fastboot boot`） | `out/Mu-chenfeng-p08-keys.img` | 1,163,264 | `fa1cea749bc8cd3ac772b47aac70d32587bd8be54f24ec9330c2a4706ba953a0` |
| 回退目标 `pre-experiment`（P0-7 A 槽测试镜像） | `out/vendor_boot-chenfeng-p07-fat96.img` | 100,663,296 | `2cb62ec6708dbcdafeb48e287eff9cd077ee3ed8e7db27d4427f82eee983db11` |
| 回退目标 `stock`（原厂） | `C:\cf\restore\vendor_boot-stock.img` 与 `out/restore/vendor_boot-stock.img` | 100,663,296 | `0bf4a80a28ee09168bcc5b99d56c07d0372dd6e2a1167b55f88a4950acecfdab` |
| 候选清单 / 打包器 | `out/p09b-jk_wxey4/manifest.json` / `diagnostics/p09b/pack.py` | — | `000dfd87…` / `473e6bc0…`（与清单 `script_sha256` 一致） |
| 单槽回退工具 | `scripts/rollback-vendor-boot.py` | — | `2c412d39…`（回退模拟报告记录同一摘要） |

- `build-logs/p0-8/SHA256SUMS` 8 项全部校验通过（Mu 60801 镜像、P0-7 镜像、解包 EFI、`source.diff`）。
- 候选 vendor_boot 与 `vendor_boot-stock.img` 结构对照：`dtb`、`bootconfig`、`vbmeta`、`ramdisk_address`、`partition_bytes`、`table_count`、`table_entry` 完全一致；header 仅在偏移 24..27（ramdisk 大小）不同；AVB footer 前缀 `AVBf` 与 ramdisk 表尾部（偏移 8 之后）保持不变；候选 ramdisk 29,357,232 B（< 32 MiB 预算），首表项大小等于 ramdisk 长度。
- 候选解压后 EFI 四文件摘要与清单一致：`kernel.macho` `170b7605…`、`kernel.macho.adt` `e2a0a007…`、`kernel.macho.trustcache` `d716524c…`、`unixnu.toml` `e7bb96c7…`。
- Mu 镜像头：`ANDROID!`，boot header v4，kernel_size 1,147,075 B。
- **不要使用** `out/vendor_boot-chenfeng27-firstboot.img`（当前 `51a1764e…`，旧首屏镜像，FAT32 SPC=8 几何会被 EDK2 拒绝且内含旧 ADT/原始 TrustCache）；`preflight_p09c.py` 会记录并排除它。

一键复查：

```bash
python3 -B diagnostics/p09b/preflight_p09c.py
# 末行: PASS preflight P0-9C artifacts and reviewed tooling (offline, no device access)
```

## 2. 授权前代码复验

| 检查 | 命令 | 结果 |
|---|---|---|
| 产物/结构/回退报告预检 | `python3 -B diagnostics/p09b/preflight_p09c.py` | **通过**（全部摘要、结构保持、既有布局/回退报告） |
| P0-9B.1 布局验证 | `python3 -B diagnostics/p09b/layout_check.py` | **通过**：4 个示例可放下、10 个拒绝、4 个摘要错配拒绝（`OFFLINE_EXAMPLE_FITS_RUNTIME_UNVERIFIED`） |
| 单槽回退模拟 | `python3 -B diagnostics/p09b/rollback_sim.py` | **22/22 通过**（2 预览零 fastboot、2 成功、18 拒绝；零禁止命令） |
| 回退预览（Windows Python 3.12） | `Python312\python.exe scripts\rollback-vendor-boot.py --target pre-experiment --serial <serial>` | 预览通过、退出 0、零 fastboot 调用（stock 目标同样） |
| 构建可追溯性 | `python3 -B diagnostics/p09b/traceability_check.py` | **通过**（严格身份正例 + 10 负例、ADT 审计、预链接策略、CI 日志拒绝、单元测试） |
| `ios27` 单元测试 | `python3 -B -m unittest discover -s ios27 -p 'test_*.py'` | **58 项通过** |
| NativeUfs Linux 回归 | `cd chenfeng-m1/NativeUfs && python3 -B tests/run_linux_regression.py` | **14 通过，0 跳过，0 失败**（含两个 QEMU 入口） |
| 静态解析 | `bash -n` 跟踪 `.sh` / Python AST / PowerShell AST | 1,420 个 sh 0 失败；Python AST 全部通过；12 个 ps1 通过 |

> 注：本轮预检复跑会生成新的 `out/p09b-*` 目录（被 Git 忽略）；`build-logs/sm8635/ios-27.0.1-24A446/` 的 `report.json`、`adt-memory.json`、`ci-identity.json` 已是更新后的基线（旧基线保存在 `report-89ce9fe0.json`、`adt-memory-89ce9fe0.json`）。

## 3. P0-9C 授权后执行清单（现在不执行）

前提：用户明确授权本次真机操作；手机进入 **bootloader fastboot**（脚本不自动从 Android 重启、不探测）。

1. 记录现场（只读）：`fastboot devices`；`fastboot getvar product` 应为 `chenfeng`；`current-slot` 应为 `a`；`is-userspace` 应为 `no`；`partition-size:vendor_boot_a` 应为 `0x6000000`；任一不符立即停止并重新评估。
2. 记录并核对本地文件完整 SHA-256（见第 1 节表）；特别是候选 `d3d13fe6…` 与 Mu `fa1cea74…`，不要使用 `run-image.ps1` 默认的 `C:\cf\uefi.img` 或旧首屏镜像。
3. 唯一写入：`fastboot flash vendor_boot_a out\p09b-jk_wxey4\vendor_boot-chenfeng-p09b.img`，检查退出码 0 且输出含 `Writing 'vendor_boot_a' ... OKAY`；不改动 B 槽、`misc`、`metadata`、`userdata`、`boot`、`init_boot`、`dtbo`、`vbmeta`。
4. 临时引导：`fastboot boot out\Mu-chenfeng-p08-keys.img`（不改动 boot 分区），检查退出码 0。
5. 观察并拍照/录像记录：60801 诊断页/按键页 → 菜单（禁用自动倒计时，需按键回车）→ 阶段 `13 READ TRUSTCACHE` 之后的 `14 VIDEO / MEMORY`、`15 BEFORE MAP` 及后续文本。验收最低目标：到达 **14**；到 **15** 记录内存图；只有明确内核输出（如 XNU 控制台/panic 文本）才算进入 XNU。若停在 13 或出错，完整记录屏幕文本、`fastboot` 输出、镜像 SHA 和最后标记后停止。
6. 回退（另需按现场结果决定目标）：
   - 回到实验前 P0-7 A 槽测试镜像：`python scripts\rollback-vendor-boot.py --target pre-experiment --serial <serial> --commit --log rollback.log`
   - 恢复原厂 vendor_boot：`python scripts\rollback-vendor-boot.py --target stock --serial <serial> --commit --log rollback.log`
   - 回退工具只写 `vendor_boot_a`，不写 B 槽/`misc`/`metadata`/`userdata`，不自动重启；若需恢复 Android 正常启动而 `pre-experiment` 仍非原厂，应选 `stock`（并另行评估是否还需要完整恢复流程）。
   - **不要使用** `C:\cf\restore\restore-android.ps1`（旧默认双槽+misc+清数据）或仓库旧 `restore-android.ps1` 执行单槽回退。
7. 保留完整日志与照片；结束后恢复设备到用户确认的状态。

## 4. 仍无法离线消除的测试风险

- **运行时内存分配未证**：P0-9B.1 仅证明在 MR3 描述符起点假设 `0x8c0000000` 下，60801 `PlaceImage` 能把当前候选放入默认 256 MiB 窗口（Used `0x5974000`，窗口 `[0x8c0004000,0x8d0004000)`）。真实 UEFI 内存图是否存在连续空闲区、`AllocateWindow` 是否分配到该地址、实际保留区是否冲突，仍需实机屏幕/日志确认；失败时会出现 `NO WINDOW` 等诊断文本。
- **内核与用户态版本差异**：本地 XNU 源为 Darwin 25.5.0 / XNU 12377.121.6 预链接产物，目标原厂缓存为 Darwin 27.0.1 / XNU 13432.2.10；ABI 兼容性未证明，进入内核后可能 panic 或无输出。
- **视频控制台**：GOP 帧缓冲静态配置与 Mu SimpleFb 一致（`0xe3940000`、1236×2750×32、stride 4944），但 `ReadBootVideo` 在无 GOP 时返回全零且 XNU `PE_create_console` 的实际输出未实测；可能需拍照区分 panic 与黑屏。
- **60801 镜像行为**：`Mu-chenfeng-p08-keys.img` 为 P0-8 诊断构建（有按键/阶段标记、菜单无自动倒计时），需要人工按键；不是 P0-9C 专用新镜像。
- **回退工具仅在假 fastboot 下验证**：未覆盖真实 fastboot 输出差异、USB 断连、写入中断、设备端 AVB 或槽位损坏；真实设备当前槽位、`vendor_boot_a` 实际内容未知（不能仅凭历史日志假定仍为 P0-7 镜像，执行前须现场核对）。
- **`pre-experiment` 不是原厂**：它恢复的是 P0-7 留下的测试镜像；若目标是恢复可正常启动的 Android 原厂状态，应使用 `stock` 并按需另行完整恢复。
