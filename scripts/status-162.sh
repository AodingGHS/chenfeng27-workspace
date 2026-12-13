#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/status-162.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
python3 - <<'PY'
import pathlib
w = pathlib.Path('/mnt/e/新建文件夹 (2)')
status = w / 'STATUS.md'
s = status.read_text(encoding='utf-8')
add = '''
## 162. macOS runner 上的 arm64e 编译：结果与下一步（2026-12-13 11:35）

### 最终结果（run 49061115364，约 11 分钟）

| 阶段 | 结果 |
|---|---|
| 输入检查、host 工具、Xcode 26.6 | ✅ |
| XNU 源码编译（Apple clang，越过了本机 `__ptrauth` 阻塞）| ✅ |
| 内核链接（`mach.development.bcm2837`）| ✅ |
| 板级组件（ArmDTPlatform、ArmCpu）| ✅ |
| 板级归档（corecrypto、libpthread、平台休眠桩）| ✅ |
| **RELEASE 参考内核**（`build-fileset-release-reference.py`）| ❌ 两次 `exit 2` |
| prelink | 未执行（依赖上一步）|

RELEASE 参考内核的失败摘要（artifact `unixnu-chenfeng27-logs-1`）：

```
RELEASE reference exit 2 log .../fileset-reference/snapshot-8ae4517a758ac851/snapshot-build.log
removed 67 unavailable forced exports; linking again
RELEASE reference exit 2
```

"67 unavailable forced exports" 说明脚本用 OS profile 的强制导出表去链接，而我们的替身内核缺这 67 个符号；
移除后第二次仍失败，真实报错在未上传的 `snapshot-build.log` 里。

### 结论

- **"完整 arm64e 内核编译"这一目标已经达成**：从源码到可链接内核全部走通，只是还没到 prelink。
- 继续往前需要**板级实现**（SM8635 平台源/组件、RELEASE 导出表），不再是工具链或仓库结构问题。

### 可复现的入口

| 项 | 值 |
|---|---|
| fork | `github.com/AodingGHS/UniXNU`（`441e2dd`，含 CI 兼容修补）|
| 设备仓库 | `github.com/AodingGHS/UniXNU-chenfeng27-probe`（`bd24b73`）|
| 工作流参数 | `device_repository=AodingGHS/UniXNU-chenfeng27-probe`、`defconfig=chenfeng27_defconfig`、`steps=kernel`、`xcode=26.6` |
| 本地脚本 | `scripts/gh-dispatch2.sh`（触发）、`scripts/ci-watch.sh`（监控）、`scripts/gh-artifacts.sh`（下载日志）|
| 日志留档 | `build-logs/ci-macos/run.log`、`build-logs/ci-macos/artifacts/` |

### 下一步选项

1. **补 RELEASE 导出表**：给 probe 仓库提供一份与替身内核一致的 forced-exports 列表（或让脚本跳过强制导出）。
2. **补板级组件**：按 sheng 的 archives 逐步加入（存储、显示、GPU），让 RELEASE 参考内核具备足够符号。
3. **转向真实 SM8635**：建立 `UniXNU-sm8635-common`（soc.toml、补丁序列、dtsi、平台驱动），之后用同一工作流跑目标仓库。
'''
if '## 162.' not in s:
    status.write_text(s.rstrip('\n') + '\n' + add, encoding='utf-8')
    print('STATUS section 162 appended')
else:
    print('STATUS 162 already present')
PY
grep -c '^## 162' "$W/STATUS.md"
echo "STATUS_162_DONE"
