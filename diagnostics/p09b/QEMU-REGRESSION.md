# NativeUfs QEMU 原入口修复与 Linux 回归 · 2026-12-15

离线检查，未连接手机、未执行任何设备命令。本轮按 `HANDOFF-P09B.md` 第 5 节“QEMU 两个入口需要可移植修正”与第 6 节第 5 项处理。

## 修复内容

| 文件 | 修改 |
|---|---|
| `chenfeng-m1/NativeUfs/tests/RootCommandsArm64.cpp` | 补充 `kIOReturnUnsupported=0xe00002c7` 常量；`check_arm64_root_commands.py` 原入口恢复编译与运行（保留其既有 `-Wno-unused-function`，其余仍 `-Werror`） |
| `chenfeng-m1/NativeUfs/RootCommands.h`、`RootQueue.h` | 对仅在部分构建中使用的辅助函数 `hostQueryReadDesc`、`hostRpmbScsi`、`hostListConflict` 标注 `[[maybe_unused]]`，使 `RootPathBridge.cpp` 在 `-Wall -Wextra -Werror` 严格编译下不再因未用函数失败（不降级警告） |
| `chenfeng-m1/NativeUfs/tests/root_path_fixture.py` | `build_library` 按平台生成共享库：macOS 用 `-dynamiclib` / `root-path.dylib`；Linux 用 `-shared -fPIC` / `root-path.so` |
| `chenfeng-m1/NativeUfs/tests/check_qemu_root_commands.py` | 自动探测 VerifiedRoot（`~/UniXNU-fork/kits/VerifiedRoot`、`~/UniXNU/kits/VerifiedRoot`、工作区 `kits/VerifiedRoot`）与 OpenSSL 前缀（macOS `brew`，Linux `/usr`）；仍支持显式 `--verified-root` / `--openssl-prefix` |
| `chenfeng-m1/NativeUfs/tests/check_root_path_host.py` | OpenSSL 前缀同样支持 Linux `/usr` 回退 |
| `chenfeng-m1/NativeUfs/tests/run_linux_regression.py`（新增） | Linux 回归入口：宿主 C++ 测试、VerifiedTableCache、legacy descriptor 对比、EL1 TCG（arm64 QEMU）、Qtest UFS 根窗口（qemu）一次跑完；依赖缺失记为 `SKIP` 并给出原因，真实失败记 `FAIL` 并返回非零；写 `report.json` |

## 实际运行

```bash
cd chenfeng-m1/NativeUfs
python3 -B tests/run_linux_regression.py --output /tmp/ufs-linux-reg
```

本次结果：**passed=14 skipped=0 failed=0**（报告 `/tmp/ufs-linux-reg/report.json`）。明细：

- 宿主测试（GCC 15.2，`-fsanitize=address,undefined`）：`ChenfengM1`、`CompletionWait`、`RootCommands`、`RootDiagnostics`、`RootPublication`、`RootWindowRead`、`SmmuTakeover`、`TransferPoll`、`RootLayout`（OpenSSL）、`VerifiedTableCache`（VerifiedRoot+OpenSSL）全部通过；`RootCommandsBridge.cpp` 目标文件编译通过。
- `check_legacy_descriptors.py --compiler g++`：`PASS 14 legacy/current descriptor comparisons`。
- `check_arm64_root_commands.py`（QEMU 10.2.1 EL1 TCG）：5 个用例全部通过（low/high/high-inner-shareable/truncated-high/virtual-as-physical）。
- `check_qemu_root_commands.py`（QEMU 10.2.1 Qtest）：根布局/窗口/RPMB/写窗口测试通过（report 记录 3 条结果，含 image_after）。

## 仍未证明 / 注意

- 这些是主机/QEMU 模拟，不是 SM8635 硬件验证：不覆盖 XNU 调度、真实 cache coherency、SM8550/SM8635 SMMU/总线/时序、USB 或真机 SMMU 接管安全性。
- `RootCommandsArm64.cpp` 的 `-Wno-unused-function` 仍保留（用于宿主侧辅助函数）；`RootPathBridge` 已不再依赖任何用于消除警告的降级选项。
- 未改动 `NativeUfs` 实机启用状态；高风险存储接管仍需先完成失败路径零写入/零清零证明（见 `HANDOFF-P09B.md` §5）。
