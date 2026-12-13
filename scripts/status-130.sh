#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/status-130.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
python3 - <<'PY'
import pathlib
w = pathlib.Path('/mnt/e/新建文件夹 (2)')
status = w / 'STATUS.md'
s = status.read_text(encoding='utf-8')
add = """
## 130. 实验矩阵补齐：nostop 变体与统一内核（2026-12-12 10:28）

新增 `native-ufs-nostop=1`：跳过 `hostStopQueue()` 的 `UTRLRSR=0`，也不在启动时重写 `UTRLRSR`，
只改 `UTRLBA/UTRLBAU` 后直接敲门铃——**故意违反规范**，用于判定"停-启序列是否就是破坏状态的操作"。

统一内核：`8572dd437d02a9a0…`（含 linkstart / tm / ring / fwcmd / nostop / regdump / reset / pwr-sweep）。

### 现在的镜像矩阵

| 镜像 | 参数 | 判定目标 |
|---|---|---|
| `vb-ls2tm.img` | linkstart=2 tm=1 | 补齐 EDK2 两步后能否读取（规范内首选）|
| `vb-nostopls.img` | nostop=1 linkstart=2 tm=1 | 不停列表 + 补齐两步 |
| `vb-nostop.img` | nostop=1 | 只验证"不停列表" |
| `vb-ring.img` | ring=1 | 门铃在固件状态是否可用 |
| `vb-fwcmd.img` | fwcmd=1 | 把命令写进固件列表再敲门铃 |
| `vb-linkstart.img` | linkstart=1 | 只看 0x16 返回码/ULSS |
| `vb-tm.img` / `vb-tm-doorbell.img` | tm=1 / tm=1+doorbell=1 | 任务管理列表假设 |
| `vb-regdump.img` / `vb-reset.img` / `vb-pwrsweep.img` | — | 兜底诊断 |

值守脚本当前目标 `vb-ls2tm.img`（规范内首选）；若失败按矩阵顺序人工推进即可。
"""
if '## 130.' not in s:
    status.write_text(s.rstrip('\n') + '\n' + add, encoding='utf-8')
    print('STATUS section 130 appended')
else:
    print('STATUS 130 already present')
PY
grep -c '## 130' "$W/STATUS.md"
echo "STATUS_130_DONE"
