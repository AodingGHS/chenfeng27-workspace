#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/status-192.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
python3 - <<'PY'
import pathlib
p = pathlib.Path('/mnt/e/新建文件夹 (2)/STATUS.md')
s = p.read_text(encoding='utf-8')
add = '''
## 192. 第二阶段彻底闭环：CI 就地 PlaceImage 全路径校验通过（2026-12-14 05:50）

目标达成：在无 Mac 环境下，通过 GitHub Actions 就地完成真实 iPhone 24A446 `kernel.macho` 的
PlaceImage 全路径校验，全程未上传任何二进制。

### 实现

- 设备仓新增 `scripts/verify-loader/`（`run.sh` + `loader_header_host.cpp` + `DarwinBoot.c`）：
  `run.sh` 打印 size/SHA-256 → 抽 DarwinBoot 四段解析器 → `xcrun clang++` 编 harness →
  对真实 kernel.macho 跑 ParseKernel/PlaceImage → 7 项布局校验 → 写 `<out.log>`。
- `macos.yml` 在「Build kernel」之后、「Collect the text logs」之前加 `Verify the loader layout`
  步骤（`$WORK/kernel/kernel.macho` → `$WORK/logs/loader-header-verify.log`），复用 `*.log` 脱敏上传。
- 修复：`xcrun clang++` 带空格被当单个命令名（exit 127），改为数组展开 `"${CXX_ARGS[@]}"`。

### 验收结果（run `49167114658`，success）

| 项 | 值 |
|---|---|
| kernel.macho | 93,634,560 字节，sha256 `0839e9a0…` |
| 入口 | `0xfffffff00ad82488` |
| 跨度 | `0x594c000`（= 字节数）|
| physBase（pa）| `0x8c0004000` |
| PlaceImage | **PASS**（返回 0，无成员头/对齐/截断失败）|
| artifact | 仅 `*.log`（67,881 字节），无二进制 ✓ |
| 跨度 vs MR3 | 落 `[0x8c0000000, 0xb00000000)`，与 249.5 MiB 保留区零重叠 ✓ |

### 落盘

- `porting.toml`：`[kernel].state` → "kernel built and loader verified in CI"，新增 `[loader]` 段
  （run_id / 两仓 commit / kernel sha256 / entry / span / physical_base / place_image=PASS）。
- `loader-header.md`：追加就地校验章节（含完整 harness 输出与结论）。

### 门禁结论

**满足进入第三阶段（显示/控制台早期可见性 + UFS）的条件**：加载器头校验 + /memory 节点 + 四元组
一致性三个硬阻塞全部闭环，且 CI 全绿、二进制零泄漏。下一阶段按建议顺序：先 GOP 帧缓冲早期可见性，
再攻 UFS。
'''
if '## 192.' not in s:
    p.write_text(s.rstrip('\n') + '\n' + add, encoding='utf-8')
    print('STATUS section 192 appended')
else:
    print('STATUS 192 already present')
PY
grep -c '^## 192' "$W/STATUS.md"
echo "STATUS_192_DONE"
