#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/status-108.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
python3 - <<'PY'
import pathlib
w = pathlib.Path('/mnt/e/新建文件夹 (2)')
status = w / 'STATUS.md'
add = """
## 108. UFS 真机推进（2026-12-11 07:5x）：控制器✓ DMA✓ SMMU✓，卡在队列/命令阶段

### 108.1 今天在真机上确认的里程碑

| 里程碑 | 证据 |
|---|---|
| 驱动进内核 + 匹配 | `NATIVE_UFS inspect` 有输出（probe=2）|
| 控制器可访问 | `gdsc=f822f800`(PWR_ON)、`axi/ahb/unipro/...=1`、`cap=d5c7031f`、`ver=000400`、`hcs=1`、`hce=1`、`utrlba=c22f1000` |
| 类名冲突修复 | 之前 `IOBlockStorageDriver` 重复 panic；改为注册 `UniXNUBlockStorageDevice` 后消失 |
| DMA 分配 | 大块物理连续分配会阻塞（pageout 未起）；`native-ufs-dma=1`（单槽布局）分配成功（trace 1）|
| SMMU | ①已有 stream 0x60 映射（`smr=80000060 s2cr=1`，translation→CB1）被判冲突 → 改为接管；②`reserved context bank not bypass` → 改为接管流自己的 context bank（关 SCTLR、改 bypass）→ **trace 5 通过** |
| 当前 | trace 5（SMMU 之后）之后卡住，命令等待上限（20M 次）未触发 |

### 108.2 当前驱动改动清单（`~/chenfeng-local/drivers/NativeUfs/`）

| 文件 | 改动 |
|---|---|
| `NativeUfs.cpp` | compatible 接受 `qcom,ufshc`；provider 接受 `IOPlatformDevice`；`hostTrace(step,name)` + trace 0/1/2/3/4/5；`native-ufs-dma=<n>` 起始尺寸；命令等待 20M 次上限 panic |
| `SmmuTakeover.h` | 匹配流条目即接管；流自身 translating 的 CB 一并接管（`ownBank`），配置器对该 bank 写 SCTLR/CBAR/S2CR |
| `GccUfs.h` | SM8550 版（来自 `github.com/UniXNU/ShengUfs` pin `8f7ea0f2…`）|

### 108.3 下一步

在 SMMU 之后到首个命令之间再插 trace（队列使能、设备唤醒、LUN 就绪等待），把卡点收到一行。
"""
text = status.read_text(encoding='utf-8')
if '## 108. UFS 真机推进' not in text:
    status.write_text(text.rstrip('\n') + '\n' + add, encoding='utf-8')
    print('appended section 108')
else:
    print('already present')
PY
echo "STATUS_108_DONE"
