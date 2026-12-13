#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/ios27-report.log"
mkdir -p "$(dirname "$LOG")" "$W/build-logs/ios27-20261213"
exec >"$LOG" 2>&1
cp -f "$W/build-logs/env-status.log" "$W/build-logs/ios27-20261213/" 2>/dev/null
cp -f "$W/build-logs/av-fetch2.log" "$W/build-logs/ios27-20261213/" 2>/dev/null
cp -f "$W/build-logs/availability-1572b.log" "$W/build-logs/ios27-20261213/" 2>/dev/null
cp -f "$W/build-logs/ptrauth-screen.log" "$W/build-logs/ios27-20261213/" 2>/dev/null
cat > "$W/ios27/REPORT-20261213.md" <<'EOS'
# iOS 27.0.1（24A446 / d93ap / arm64e）离线复现报告

日期：2026-12-13　执行环境：本机 WSL + 项目根 `E:\新建文件夹 (2)`
本报告只记录**可复现的离线结果**，不含真机结论。

## 1. 复现结果：六项检查全部通过

| 命令 | 退出码 | 关键输出 |
|---|---|---|
| `Get-FileHash ios27/config-check/libChenfengUfsDiag.a` | — | `f0766774fb1a1b6befcbb3c363520f44f477a2c2d9d1782b525f755e452754bf`，与 `ufs.sha256` 一致 |
| `python3 -B ios27/check_board.py` | 0 | `Dependencies: 31 39 HID personalities: 11` |
| `bash ios27/check_xnu.sh` | 0 | clang 21.1.8；5 个 WKdm 汇编对象均为 `arm64e (caps: PAC00)`，符号齐全 |
| `bash ios27/check_handoff.sh` | 0 | `handoff.o` 为 arm64e；3 组主机测试 PASS（含 ASan/UBSan）|
| `bash ios27/check_ufs.sh` | 0 | 21 条警告；`NativeUfs.o` 为 arm64e；`libChenfengUfsDiag.a: OK` |

仓库提交核对：

| 仓库 | HEAD | 版本 |
|---|---|---|
| `~/chenfeng-local/ios27/xnu` | `ac9718fb1af618d5ce8678d0dc6e8a58f252216f` | xnu-12377.121.6 |
| `~/chenfeng-local/ios27/IOStorageFamily` | `7edb88fbae296fb7c8ce2f64e115e116e566d51c` | IOStorageFamily-337.100.1 |

## 2. 已完成：AvailabilityVersions 157.2 恢复

- 之前 `~/chenfeng-local/ios27/AvailabilityVersions` 只有空 `.git`，缓存工具是 141.1（来自 `~/UniXNU/out/feeds/AvailabilityVersions-1c8ff76f`，ios 版本到 **18.0**）。
- 本次通过代理拉取指定提交 `149b1777f3e8c2133042d8e188f72e3adf6a7110`（`AvailabilityVersions-157.2`），安装到稳定路径
  `~/chenfeng-local/ios27/availability-157.2/`（含 `availability`、`availability.pl`、`availability.dsl`、`templates/`）。
- `ios27/check_ufs.sh` 中的两处旧工具路径已替换为该稳定路径（用 `cp` 而非 `ln -s`，因为工具按 `argv[0]` 所在目录查找 `availability.dsl`）。旧缓存**未改动**，仍可对照。
- 重跑 `check_ufs.sh`：退出码 0，诊断库哈希**不变**（`f0766774…`），说明替换工具未影响产物。

### 需要项目注意的观察

两版工具覆盖的 iOS 版本都到不了 26/27：

| 工具 | `--ios` 最大版本 |
|---|---|
| 旧缓存（141.1） | 18.0 |
| 157.2（本次恢复） | 17.3 |

`make_posix_availability.sh` 本身不依赖该工具（POSIX 版本表内置），`check_ufs.sh` 只用它生成 `versions` 文件。
若后续步骤需要 iOS 26/27 的 availability 数据，公开仓库当前不含，需要另找来源或由项目补充。

## 3. 未通过：arm64e 四参数 `__ptrauth` 无可用编译器

### 结论

本机三个 clang 全部拒绝四参数形式：

| 工具链 | 版本 | 四参数 `__ptrauth` | 三参数 |
|---|---|---|---|
| `/usr/bin/clang` | 21.1.8 | ❌ `must take between 1 and 3 arguments` | ✅ |
| `/opt/unixnu-linux/llvm/bin/clang-24` | 24.0.0git | ❌ 同上 | ✅ |
| `/opt/unixnu-linux/CommandLineTools/usr/bin/clang` | 24.0.0git（同一构建）| ❌ 同上 | ✅ |

且**没有**随项目提供 Apple clang 工具链（`compiler-toolchain.tar.zst` 之类不在本机）。

### 为什么这是 arm64e 的硬阻塞

`xnu-12377.121.6` 在 `libkern/os/base.h` 与 `iokit/IOKit/IOCircularDataQueueImplementation.h` 中定义：

```c
#define OS_PTRAUTH_SIGNED_PTR_AUTH_NULL(type) \
    __ptrauth(ptrauth_key_process_independent_data, 1, ptrauth_string_discriminator(type), "authenticates-null-values")
```

该宏在 `__has_feature(ptrauth_calls)` 为真时展开。使用点共 **11 处**，且都在核心结构里：

```
bsd/sys/ucred.h            struct label * ... cr_label
osfmk/kern/task.h          ipc_port_t ... twe_pdrequest
osfmk/ipc/ipc_port.h       ip_mqueue.ip_destination / ip_twe 等
osfmk/ipc/ipc_service_port.h
```

iPad 27 的既有构建是 **arm64**（`ptrauth_calls` 为假，宏展开为空），所以历史上没暴露；
iPhone 27 必须 **arm64e**，只要包含这些头就会触发。

### 影响

- 单独 UFS 诊断对象能编译（它不包含上述核心头），但这**不代表**完整 XNU 能编译。
- 把宏改成三参数会让 11 个字段失去"空值也认证"的语义（ABI/行为变化），不能作为交付内核；
  只能用于"继续编译、记录下一个错误"的临时实验。

## 4. 尚未开始的环节

| 环节 | 状态 | 阻塞原因 |
|---|---|---|
| 完整 arm64e 内核编译 | 未开始 | 四参数 ptrauth 工具链缺失 |
| SM8635 平台源 / 驱动归档 / 构建规则 | 未开始 | 配置目录 `ios27/config-check/socs/sm8635/` 仅含标识 |
| 设备树 / 信任缓存 / 验证策略 | 未开始 | 依赖上两项 |
| 屏幕诊断、CFUM 只读验证 | 未开始 | 需先有可链接的内核 |
| 真机启动 | 未做 | 本次未操作手机（按要求）|

## 5. 建议的下一步（按性价比排序）

1. **拿到支持四参数 ptrauth 的 Apple clang**（macOS 上的 Xcode 15+，或用项目文档提到的
   `compiler-toolchain.tar.zst`），这是唯一不改变语义的路。拿到后先跑 `ios27/compiler_feature.cpp`
   与包含 `ucred.h`/`task.h`/`ipc_port.h` 的真实 TU 验证。
2. 若必须在 Linux 上推进：在**隔离副本**里把上述两个头文件改成三参数形式，仅用于
   "编译到下一个错误"，并明确该产物不可作为交付内核；同时把 11 个字段列为 ABI 风险项。
3. 补齐 SM8635 平台源与板级配置（当前只有 69 字节的 `soc.toml` 标识），再谈链接与真机。
4. 核对 iOS 26/27 的 availability 数据来源（公开 157.2 只到 17.3）。

## 6. 复现命令

```powershell
cd "E:\新建文件夹 (2)"
Get-FileHash .\ios27\config-check\libChenfengUfsDiag.a
Get-Content  .\ios27\config-check\ufs.sha256
wsl.exe -e python3 -B ios27/check_board.py
wsl.exe -e bash ios27/check_xnu.sh
wsl.exe -e bash ios27/check_handoff.sh
wsl.exe -e bash ios27/check_ufs.sh
```

本轮日志：`build-logs/ios27-20261213/`（环境、抓取、工具安装、编译器筛选）。
EOS
echo "report: $(wc -l < "$W/ios27/REPORT-20261213.md") lines"
ls -l "$W/build-logs/ios27-20261213/"
echo "IOS27_REPORT_DONE"
