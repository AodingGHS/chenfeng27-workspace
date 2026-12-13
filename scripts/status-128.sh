#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/status-128.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
python3 - <<'PY'
import pathlib
w = pathlib.Path('/mnt/e/新建文件夹 (2)')
status = w / 'STATUS.md'
s = status.read_text(encoding='utf-8')
add = """
## 128. 从 mu（UEFI）源码找到缺失的一步：DME_LINKSTARTUP 操作码是 0x16（2026-12-12 10:25）

mu-silicium 自带 EDK2 的 UFS 协议栈（`Mu_Basecore/MdeModulePkg/Bus/Ufs/`），它在这台机器上
**能读盘**，因此其初始化顺序就是"已知可用"的参考实现。

### 对照结论

| 步骤 | EDK2（可用）| 本驱动（挂死）|
|---|---|---|
| 控制器使能 | HCE 0→1，等 HCE=1 | 相同（不重配 HCE）|
| **链路启动** | `UIC DME_LINKSTARTUP`，**操作码 0x16**，随后等 `IS.ULSS`(bit8) | **用 0x07**（未定义），所以永远返回 `0xa`，链路从未被真正训练 |
| 任务管理列表 | UTMRLBA/UTMRLBAU + **UTMRLRSR(0x80)=1** | **完全没有** |
| 传输列表 | UTRLBA/UTRLBAU + **UTRLRSR(0x60)=1**，**从不 stop** | 先 stop（UTRLRSR=0）再启、并改 UTRLBA |

EDK2 的寄存器表（`MdePkg/Include/IndustryStandard/UfsHci.h`）与本驱动一致，确认：
`0x58 UTRLDBR / 0x5C UTRLCLR / 0x60 UTRLRSR / 0x70-0x80 任务管理`，以及
`HCS.DP=bit0`、`HCS.UCRDY=bit3`、`IS.ULSS=bit8`、`IS.UCCS=bit10`、`CAP_64ADDR=bit24`。

### 新增探针

| 参数 | 行为 |
|---|---|
| `native-ufs-linkstart=1` | 发 0x16 + 等 ULSS，然后 panic 打印 `code/is/ulss/hcs/dp/uec*` |
| `native-ufs-linkstart=2` | 同上但**继续**跑完整路径（不再 panic）|

镜像（内核 `f3866e7d…`）：

- `C:\\cf\\vb-ls2.img` = `ba9691c2aa4946db…` ← **值守脚本当前目标**
- `C:\\cf\\vb-linkstart.img` = `af8b59af9ff7578d…`（只看结果码）

若 ls2 能跑过首条命令，说明"链路未训练"就是根因；届时把 link startup 移到 stop/start 之前
（与 EDK2 顺序一致）并补上任务管理列表，即形成完整修复。
"""
if '## 128.' not in s:
    status.write_text(s.rstrip('\n') + '\n' + add, encoding='utf-8')
    print('STATUS section 128 appended')
else:
    print('STATUS 128 already present')
PY
grep -c '## 128' "$W/STATUS.md"
echo "STATUS_128_DONE"
