#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/status-132.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
python3 - <<'PY'
import pathlib
w = pathlib.Path('/mnt/e/新建文件夹 (2)')
status = w / 'STATUS.md'
s = status.read_text(encoding='utf-8')
add = """
## 132. 原始状态快照：native-ufs-pristine（2026-12-12 10:31）

新增 `native-ufs-pristine=1`：在 `hostBringUp` **任何写操作之前**打印控制器全部寄存器并 panic。
这是"ABL 交接时、其自身命令可用"的那个状态，我们此前从未观测过。

镜像：`C:\\cf\\vb-pristine.img`（内核 `436b620062d2ea53…`，sha256 `1bfd820b3733905f…`）。

打印内容：

```
cap ver hcs hce is ie
utrlba utrlbaU utrldb utrlsr(0x60) utrlclr(0x5c)
utmrlba utmrlbaU utmrldb(0x78) utmrlrsr(0x80)
uecpa uecdl uecn uect uecdme
utriacr
```

判读要点：

| 字段 | 期望（可用状态）| 若不符 |
|---|---|---|
| `utrlsr` | 1（ABL 的列表在跑）| 0 ⇒ ABL 结束时就停了列表 |
| `utmrlrsr` | 1（任务管理列表已发布）| 0 ⇒ 我们的任务管理列表假设需重新评估 |
| `is` | 含 ULSS(bit8) 或 0 | 有 ULSS ⇒ 链路启动过；有其它位 ⇒ 错误待清 |
| `uec*` | 全 0 | 非 0 ⇒ 链路层已有错误记录（指明是哪一层）|
| `ie` | 任意 | — |

### 值守

脚本仍以 `vb-ring.img` 为目标（功能推进优先）；`vb-pristine.img` 可在下一次开机时先跑一次取快照，
以解释后续结果。
"""
if '## 132.' not in s:
    status.write_text(s.rstrip('\n') + '\n' + add, encoding='utf-8')
    print('STATUS section 132 appended')
else:
    print('STATUS 132 already present')
PY
grep -c '## 132' "$W/STATUS.md"
echo "STATUS_132_DONE"
