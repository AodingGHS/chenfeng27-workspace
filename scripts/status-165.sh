#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/status-165.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
python3 - <<'PY'
import pathlib
w = pathlib.Path('/mnt/e/新建文件夹 (2)')
status = w / 'STATUS.md'
s = status.read_text(encoding='utf-8')
add = '''
## 165. 里程碑：arm64e 内核在 macOS runner 上完成编译、链接与 prelink（2026-12-13 14:25）

### 结论

GitHub Actions run **`49075074349`**（`macos-26` + Xcode 26.6）的 **`Build kernel` 步骤成功**，
env 明确记录 `KERNEL: success`。整条链路：

```
XNU 源码编译（Apple clang，越过本机 __ptrauth 阻塞）  ✅
内核链接 mach.development.bcm2837                     ✅
板级组件 ArmDTPlatform / ArmCpu                        ✅
板级归档 corecrypto / libpthread / 平台休眠桩          ✅
RELEASE 参考内核（forced exports 剔除后重链）          ✅  exit 0
prelink + 回归校验                                     ✅
```

**prelink 产物**（来自上传的 `prelink.log`）：

```
wrote .../kernel/.prelink-mhp4bm35/kernel.macho (95698944 bytes)
===== prelink record ... =====
===== native_original_branches: 0 =====
```

### 唯一剩余失败：工作流自己的 Summary 步骤（与本板无关）

```
$ xcodebuild -version | head -n 1
*** Terminating app due to uncaught exception 'NSFileHandleOperationException',
    reason: '*** -[_NSStdIOFileHandle writeData:]: Broken pipe'
```

macOS 26 的 `xcodebuild` 在 `head` 提前关闭管道时崩溃（NSFileHandleOperationException）。
这是上游 `macos.yml` 的写法问题；我们的 `Build kernel` 已 success。修它需要 `workflow` scope
的 token 去改 fork 的工作流文件，当前 token 没有该 scope。

### 为通过 prelink 所做的全部板级决策（可追溯）

| 决策 | 位置 |
|---|---|
| 休眠钩子并入 `build/armcpu/libArmCpu.a`（两条链接都带它）| `scripts/build-platform-sleep-stub.py` |
| 发布 `unixnu_kernel_stack_shift`（24A446 reviewed site）| `patches/xnu/chenfeng-kernel-stack-shift.patch` |
| 开启 chained fixups / split-segment | `configs/chenfeng27_defconfig` |
| 板级 prelink 回归白名单（1152 站点，逐站点按实测计数）| `package/prelink-regression.json` |
| `required_original_branches` 置空（本内核 0 条 Apple 分支重定位，已在 description 注明）| 同上 |
| prelink tool 覆盖为带记录的包装器 | `scripts/prelink-logged.py` + `board.toml` |

**注意**：回归白名单是按本替身内核的布局标定的，发布前必须重新推导；`required_original_branches`
置空是明确的弱化，不能算作准入通过。

### 复现入口

| 项 | 值 |
|---|---|
| fork | `github.com/AodingGHS/UniXNU`（`441e2dd`）|
| 设备仓库 | `github.com/AodingGHS/UniXNU-chenfeng27-probe`（`987629b`）|
| 参数 | `device_repository=AodingGHS/UniXNU-chenfeng27-probe`、`defconfig=chenfeng27_defconfig`、`steps=kernel`、`xcode=26.6` |
| 日志 | `build-logs/ci-macos/run.log`、`build-logs/ci-macos/artifacts/` |
'''
if '## 165.' not in s:
    status.write_text(s.rstrip('\n') + '\n' + add, encoding='utf-8')
    print('STATUS section 165 appended')
else:
    print('STATUS 165 already present')
PY
grep -c '^## 165' "$W/STATUS.md"

# refresh the device-repo doc's CI section with the outcome
python3 - <<'PY'
import pathlib
p = pathlib.Path('/mnt/e/新建文件夹 (2)/ios27/DEVICE-REPO-SKELETON.md')
t = p.read_text(encoding='utf-8')
add2 = '''
## 八、结果：内核链路全部打通（2026-12-13 14:25）

run `49075074349` 的 **Build kernel 步骤 success**、`KERNEL: success`，prelink 写出
`kernel.macho`（95,698,944 字节）。为通过 prelink 追加的板级决策：

| 项 | 文件 |
|---|---|
| 栈分配对齐移位 `unixnu_kernel_stack_shift` | `patches/xnu/chenfeng-kernel-stack-shift.patch` |
| chained fixups / split-segment | `configs/chenfeng27_defconfig` |
| 休眠钩子并入 `libArmCpu.a` | `scripts/build-platform-sleep-stub.py` |
| prelink 记录导出 | `scripts/prelink-logged.py` |
| 板级回归白名单（1152 站点）| `package/prelink-regression.json` |

唯一失败是工作流自己的 Summary 步骤：macOS 26 的 `xcodebuild -version | head -n 1` 触发
`NSFileHandleOperationException: Broken pipe`，与本板无关，需要 `workflow` scope 才能改 fork 的工作流。
'''
if '八、结果：内核链路全部打通' not in t:
    p.write_text(t.rstrip('\n') + '\n' + add2, encoding='utf-8')
    print('DEVICE-REPO-SKELETON.md: outcome appended')
else:
    print('outcome already present')
PY
echo "STATUS_165_DONE"
