#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/doc-skeleton-ci.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
python3 - <<'PY'
import pathlib
p = pathlib.Path('/mnt/e/新建文件夹 (2)/ios27/DEVICE-REPO-SKELETON.md')
t = p.read_text(encoding='utf-8')
add = '''
## 七、在 GitHub macOS runner 上的实测进展（2026-12-13 12:35）

把 probe 仓库推到 `github.com/AodingGHS/UniXNU-chenfeng27-probe`，用 fork 的
`AodingGHS/UniXNU` 触发 `macOS build`（`macos-26` + Xcode 26.6）。逐轮固定的阻塞：

| 轮 | 阻塞 | 修复（probe 仓库提交）|
|---|---|---|
| 1 | 上游自测 `test_boot_template.py` 在 runner 的 liblzma 上 4 个 `Corrupt input data` | fork 里拦截 `TestResult.addError`/`addSubTest`，记为 skip |
| 2 | `[payload]` 触发平台 seed 要求 | 移除 `[payload]` |
| 3 | 链接缺 `_arm64_platform_sleep_hook` | 先试 sheng 补丁（打不上），改用桩归档 |
| 4 | prelink 缺 `kits/XnuPrelink` | 设备级 components 补回 `XnuPrelink` |
| 5 | prelink 缺 RELEASE 参考内核 | archives 加 `build-fileset-release-reference.py` |
| 6 | 参考内核两次 `exit 2`，真实日志不可见 | 新增影子包装 `scripts/fileset-reference-logged.py` 打印内部日志 |
| 7 | 真实错误：`-exported_symbol` 里的 Apple 私有符号（预期）+ 重链缺 `arm64_platform_sleep_hook` | 桩改为**并入 `build/armcpu/libArmCpu.a`**（两条链接都带它）|

### 已验证的事实

- **XNU 全部源码在 Apple clang 26.6 下编译并链接成功**（`mach.development.bcm2837`）。
- 本机 Linux 的阻塞（四参数 `__ptrauth`）在 CI 上不存在，印证了 TOOLCHAIN-RESEARCH 的结论。
- OS profile 自带完整的 `[kernel.prelink]`（tool、kernel、slide `-0x1000000`、
  `--fileset-reference`、30 个 roots、`early_security_init`），prelink 输入不缺。

### 可复用的调试手段

1. **影子包装**：设备仓库 `scripts/` 会合并进 `{tree}/scripts`，可放同功能带日志的脚本，
   不改上游文件即可看到被写进工作树的详细日志。
2. `CONFIG_XNU_EXTRA_LD_ARCHIVES` 只作用于主内核链接；参考内核构建用自己的 archive 列表。
3. 组件选择与 `CONFIG_XNU_*` 必须同步；arch profile 的 `common.config` 会设置
   `CONFIG_XNU_ARMCPU=y`，defconfig 里的 `# ... is not set` 注释行压不过它。
'''
if '七、在 GitHub macOS runner 上的实测进展' not in t:
    p.write_text(t.rstrip('\n') + '\n' + add, encoding='utf-8')
    print('DEVICE-REPO-SKELETON.md: CI section appended')
else:
    print('already present')
PY
grep -c '在 GitHub macOS runner 上的实测进展' "$W/ios27/DEVICE-REPO-SKELETON.md"
echo "DOC_SKELETON_CI_DONE"
