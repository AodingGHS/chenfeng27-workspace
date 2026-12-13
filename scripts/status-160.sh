#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/status-160.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
python3 - <<'PY'
import pathlib
w = pathlib.Path('/mnt/e/新建文件夹 (2)')
status = w / 'STATUS.md'
s = status.read_text(encoding='utf-8')
add = '''
## 160. 设备仓库骨架与完整 arm64e 构建的首个真实错误（2026-12-13 10:20）

按上个回合的约定，新建两个最小设备仓库骨架（详见 [ios27/DEVICE-REPO-SKELETON.md](ios27/DEVICE-REPO-SKELETON.md)）：

| 目录 | 用途 | 结果 |
|---|---|---|
| `device-repos/UniXNU-chenfeng27` | 目标正确（SM8635）| `defconfig` 明确停在 `feeds.toml needs a source with kind = "soc" and name = "sm8635"`；上游 `UniXNU-sm8635-common` 已核实为 404 |
| `device-repos/UniXNU-chenfeng27-probe` | 诊断替身（复用 sm8550 SoC）| 源码与 81 个 XNU 补丁全部就位，编译到 **libdispatch/firehose_buffer.c** 时出现首个错误 |

### 探测仓库实际跑到的位置

1. 解析成功：arch `profiles/arch/arm64e`、soc `UniXNU-sm8550-common`、os `ipados-27.0.1-24A446`、device=probe；
2. 拉取 xnu `ac9718fb`、libplatform、libdispatch、**AvailabilityVersions `149b1777`（157.2）**、libpthread、
   corecrypto、IOStorageFamily `7edb88fb`、IOHIDFamily；
3. 应用 arch + soc + os + device 四段补丁共 81 个；
4. 编译内核支撑库时失败。

### 首个错误（原文，`build-logs/ios27-20261213/probe-kernel-bootstrap.log:4716`）

```
PrivateHeaders/sys/ucred.h:164:20: error: '__ptrauth' qualifier must take between 1 and 3 arguments
  164 |  struct label * OS_PTRAUTH_SIGNED_PTR_AUTH_NULL("ucred.cr_label") cr_label;
PrivateHeaders/os/base.h:355:47: note: expanded from macro 'OS_PTRAUTH_SIGNED_PTR_AUTH_NULL'
build-xnu-4k-baseline.sh: line 156: bash scripts/build-firehose.sh failed
```

即：四参数 `__ptrauth` 是**完整构建的第一个阻塞点**，与最小样例结论一致。

### 过程中的两处修正（骨架与参考仓库的差异）

- 设备级 `[components] include` 会**替换**继承列表；不写会要求 `[kernel] archives` 提供 Adreno740 条目；
- `patch_series` 必须包含 `soc:patches/xnu-12377/series`，否则 `zzz-boot-progress.patch` 在
  `bsd/kern/bsd_init.c:778` 处无法应用。

### 下一步

1. 把 probe 仓库推到 GitHub，用 `macOS build` 工作流（`xcode=26.6`、`steps=kernel`）跑一次，
   取得**越过 ptrauth 之后**的错误；
2. 建立 `UniXNU-sm8635-common`，让目标仓库能过 `fetch`；
3. 用真机 GPT 只读结果替换 `first_lba`/`last_lba` 占位值。
'''
if '## 160.' not in s:
    status.write_text(s.rstrip('\n') + '\n' + add, encoding='utf-8')
    print('STATUS section 160 appended')
else:
    print('STATUS 160 already present')
PY
grep -c '^## 160' "$W/STATUS.md"
echo "STATUS_160_DONE"
