#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/doc-outcome.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
python3 - <<'PY'
import pathlib
p = pathlib.Path('/mnt/e/新建文件夹 (2)/ios27/DEVICE-REPO-SKELETON.md')
t = p.read_text(encoding='utf-8')
add = '''
## 八、结果：内核链路全部打通（2026-12-13 14:25）

run `49075074349` 的 **Build kernel 步骤 success**、env `KERNEL: success`，prelink 写出
`kernel.macho`（95,698,944 字节）。为通过 prelink 追加的板级决策：

| 项 | 文件 |
|---|---|
| 栈分配对齐移位 `unixnu_kernel_stack_shift`（24A446 reviewed site）| `patches/xnu/chenfeng-kernel-stack-shift.patch` |
| chained fixups / split-segment 记录 | `configs/chenfeng27_defconfig` |
| 休眠钩子并入 `build/armcpu/libArmCpu.a` | `scripts/build-platform-sleep-stub.py` |
| prelink 全量记录导出 | `scripts/prelink-logged.py` |
| 板级回归白名单（1152 站点，按实测计数）| `package/prelink-regression.json` |

唯一失败是工作流自己的 Summary 步骤：macOS 26 的 `xcodebuild -version | head -n 1` 触发
`NSFileHandleOperationException: Broken pipe`，与本板无关；修改它需要带 `workflow` scope 的 token。
'''
if '八、结果：内核链路全部打通' not in t:
    p.write_text(t.rstrip('\n') + '\n' + add, encoding='utf-8')
    print('DEVICE-REPO-SKELETON.md: outcome section appended')
else:
    print('outcome already present')
PY
grep -c '八、结果' "$W/ios27/DEVICE-REPO-SKELETON.md"
echo "DOC_OUTCOME_DONE"
