#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/status-159.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
python3 - <<'PY'
import pathlib
w = pathlib.Path('/mnt/e/新建文件夹 (2)')
status = w / 'STATUS.md'
s = status.read_text(encoding='utf-8')
add = """
## 159. 接手 iOS 27：复现、AvailabilityVersions 157.2、arm64e 工具链阻塞（2026-12-13 10:05）

按 [AI-HANDOFF.md](AI-HANDOFF.md) 与 [BOOT-ROADMAP.md](BOOT-ROADMAP.md) 推进，完整报告见
[ios27/REPORT-20261213.md](ios27/REPORT-20261213.md)，原始日志在 `build-logs/ios27-20261213/`。

### 复现：六项检查全部通过

`libChenfengUfsDiag.a` 哈希与 `ufs.sha256` 一致（`f0766774…`）；`check_board.py` 退出 0（31 项/39 项/11 条 HID）；
`check_xnu.sh` 5 个 WKdm 对象均为 arm64e；`check_handoff.sh` 3 组测试 PASS；`check_ufs.sh` 21 条警告、arm64e 对象、库校验 OK。
仓库提交核对：xnu `ac9718fb…`（12377.121.6）、IOStorageFamily `7edb88fb…`（337.100.1）。

### 已完成：AvailabilityVersions 157.2

原目录只有空 `.git`，缓存工具是 141.1（ios 版本到 18.0）。本次按交接要求拉取
`149b1777f3e8c2133042d8e188f72e3adf6a7110`（157.2），安装到 `~/chenfeng-local/ios27/availability-157.2/`
（工具 + `availability.pl` + `availability.dsl` + `templates/`），并把 `ios27/check_ufs.sh` 的两处旧路径替换过去
（用 `cp` 而非软链，因为工具按 `argv[0]` 目录找 DSL）。旧缓存未动。重跑 `check_ufs.sh` 退出 0、产物哈希不变。

观察：公开的 157.2 DSL 只到 iOS 17.3，旧缓存到 18.0，**都到不了 26/27**；`make_posix_availability.sh`
不依赖该工具，目前只影响 `versions` 文件。

### 未通过：arm64e 四参数 `__ptrauth`

三个本机 clang（系统 21.1.8、项目 clang-24、CommandLineTools clang-24）全部报
`'__ptrauth' qualifier must take between 1 and 3 arguments`；三参数形式可编译。项目未随附 Apple clang。

该宏在 `libkern/os/base.h`、`iokit/IOKit/IOCircularDataQueueImplementation.h` 中定义，使用点 11 处，
集中在 `ucred.h`、`kern/task.h`、`ipc/ipc_port.h`、`ipc/ipc_service_port.h` 等核心结构。
iPad 27 构建是 arm64（`ptrauth_calls` 为假，宏为空），所以历史上未暴露；iPhone 27 必须 arm64e。

结论：**完整 arm64e 内核编译当前被工具链阻塞**。三参数改写只能用于"编译到下一个错误"，
不能作为交付内核（11 个字段会失去空值认证语义）。

### 下一步

1. 取得支持四参数 ptrauth 的 Apple clang（Xcode 15+ 或文档提到的 `compiler-toolchain.tar.zst`），先用
   `compiler_feature.cpp` 与包含 `ucred.h`/`task.h`/`ipc_port.h` 的真实 TU 验证；
2. 若只能在 Linux 推进：隔离副本改三参数，仅用于记录下一个错误，并把 11 个字段列为 ABI 风险；
3. 补齐 SM8635 平台源（`ios27/config-check/socs/sm8635/soc.toml` 仅 69 字节标识）与板级配置；
4. 明确 iOS 26/27 availability 数据来源。

本次未操作手机。
"""
if '## 159.' not in s:
    status.write_text(s.rstrip('\n') + '\n' + add, encoding='utf-8')
    print('STATUS section 159 appended')
else:
    print('STATUS 159 already present')
PY
grep -c '^## 159' "$W/STATUS.md"
echo "STATUS_159_DONE"
