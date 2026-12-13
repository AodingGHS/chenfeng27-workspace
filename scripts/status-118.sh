#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/status-118.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
python3 - <<'PY'
import pathlib
w = pathlib.Path('/mnt/e/新建文件夹 (2)')
status = w / 'STATUS.md'
text = status.read_text(encoding='utf-8')
add = """
## 118. 代码复查与审计（2026-12-11 19:10）

完整文档见 **[REVIEW.md](REVIEW.md)**。要点：

- 与上游 `8f7ea0f2`（`components.toml` pin）的偏差：`NativeUfs.cpp` 102 行 + `SmmuTakeover.h` 接管段；其余源文件（`GccUfs.h`、`RootQueue.h`、`RootCommands.h`、`CompletionWait.h` 等）**完全一致**。
- 偏差分三类：A 本机适配（compatible/provider）、B 平台约束（`native-ufs-dma`、`ownBank` 接管）、C 诊断脚手架（`smmu-skip`/`smmu-dump`/`irqtest`）。
- 本轮修复 5 个 bug：
  1. `gRootDiagnostic.fsrBefore` 未守卫 → `smmu-skip` 时读 `gHost.cb` 空指针；
  2. `gRootDiagnostic.cba2r` 未守卫；
  3. `hostReachable` 死代码（先 return 后又加三元）；
  4. `hostBringUp` 里 `gHost.smmuMap->getVirtualAddress()` 空指针（曾致 data abort `hostBringUp+0x5b8`）；
  5. `read32(gHost.smmu + off)` 签名错误（编译失败）。
- 审计结论：`build-native-ufs.sh` 里的 **permissive VerifiedRoot 桩让根签名校验失效**，只能用于首次启动调试；长期应回到项目标准 `component:ShengUfs` + `build-sheng-source-storage.py`。
"""
if '## 118. 代码复查与审计' not in text:
    status.write_text(text.rstrip('\n') + '\n' + add, encoding='utf-8')
    print('appended section 118')
else:
    print('already present')
PY
echo "STATUS_118_DONE"
