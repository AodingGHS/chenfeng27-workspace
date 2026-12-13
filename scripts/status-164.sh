#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/status-164.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
python3 - <<'PY'
import pathlib
w = pathlib.Path('/mnt/e/新建文件夹 (2)')
status = w / 'STATUS.md'
s = status.read_text(encoding='utf-8')
add = '''
## 164. prelink 的 reviewed site：必须发布 unixnu_kernel_stack_shift（2026-12-13 12:48）

### 突破

RELEASE 参考内核已能生成（把休眠桩并入 `build/armcpu/libArmCpu.a` 后，主内核与参考内核两条链接都拿到该符号），
构建推进到 **prelink**，出现一条极具体的错误：

```
ValueError: Reviewed site names a missing native symbol: _unixnu_kernel_stack_shift
```

### 规则（来自项目自身的设备记录 docs/.vitepress/device-records/vermeer-qusno1.toml）

> 原生 4 KiB 页的 arm64e 板子必须自己发布 `_unixnu_kernel_stack_shift`；XnuPrelink 的
> `reviewed_sites` 会直接拒绝构建，**`--allow-missing` 不覆盖 reviewed 站点**。

原因：AppleMobileFileIntegrity 以 `PAGE_SHIFT_CONST` 做栈边界检查（`sp & ((1 << shift) - 1) < 0x80`）。
16 KiB 页的内核下栈基址被下方 guard 页对齐，这是对的；原生 4 KiB 页时栈起点落在分配块内部，
会在固定调用深度误判为栈溢出（历史上表现为 AMFI 复制字典失败、errno 14）。因此 XnuPrelink 把
该读取绑定到"栈分配对齐移位"这一符号。

### 处置

从 `UniXNU-sheng/patches/xnu-12377/zzzz-sheng-ipados27-bringup.patch` 中**只抽取
`osfmk/kern/stack.c` 的 hunk**（声明 `SECURITY_READ_ONLY_LATE(uint32_t) unixnu_kernel_stack_shift`；
把 `stack_addr_mask` 改为 `roundup_pow2(kernel_stack_size + ptoa(3)) - 1`；用
`__builtin_ctzl(stack_addr_mask + 1)` 发布移位），做成
`patches/xnu/chenfeng-kernel-stack-shift.patch` 并加入设备补丁序列。

- 本地 `git apply --check` 通过（rc=0），不引入对方任何板级代码；
- probe 提交 `184c0c0`；目标仓库同步提交 `85b498f`（同时补齐 archives 与 `CONFIG_XNU_ARMCPU`）。

### 附带确认

- OS profile 自带完整的 `[kernel.prelink]`（tool、kernel、slide `-0x1000000`、`--fileset-reference`、
  30 个 roots、`early_security_init`），prelink 的输入不缺，缺的只是"符号契约"。
- 这说明 24A446 profile 的 prelink 是一份**对板子有要求的契约**：原生 4 KiB 的板子要么满足 reviewed sites，
  要么无法通过。
'''
if '## 164.' not in s:
    status.write_text(s.rstrip('\n') + '\n' + add, encoding='utf-8')
    print('STATUS section 164 appended')
else:
    print('STATUS 164 already present')
PY
grep -c '^## 164' "$W/STATUS.md"
echo "STATUS_164_DONE"
