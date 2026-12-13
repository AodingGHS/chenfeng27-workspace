#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/status-127.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
python3 - <<'PY'
import pathlib
w = pathlib.Path('/mnt/e/新建文件夹 (2)')

status = w / 'STATUS.md'
s = status.read_text(encoding='utf-8')
add = """
## 127. 预备「沿用固件列表」路径：native-ufs-fwcmd（2026-12-12 10:20）

如果 `vb-ring` 证明「门铃在未改动状态下可用」，那么问题就出在我们的 stop/start 序列上。
为此预先实现 `native-ufs-fwcmd=1`：

1. 从 `UTRLBA/UTRLBAU` 读出固件列表的**总线地址**；
2. 通过 `bus + gDmaBias` 得到内核物理地址并映射（只碰这 16 KiB）；
3. 把 `gSlotGeom[0]` 指向该内存（`ucdPhys/dataPhys` 仍用总线地址）；
4. 调用**已有的** `hostNop()`（复用经过验证的 UTRD 构造与轮询逻辑）；
5. panic 打印 `rc/ocs/db/is/utrd0/utrd2/hcs`。

安全保护（重要）：

- `gDmaBias == 0` 时**直接 panic 拒绝执行**——否则会把总线地址当内核物理地址映射，写坏无关内存；
- 仅当 `bus < 4 GiB` 时才映射。

镜像：`C:\\cf\\vb-fwcmd.img`（内核 `e8af510a…`，sha256 `c4752f2eca0a37d2…`）。
同批重建的 `C:\\cf\\vb-ring.img` = `e64e60a5476e883d…`。

### 优先级

| 顺序 | 镜像 | 触发条件 |
|---|---|---|
| 1 | `vb-ring.img` | 值守脚本当前目标；判定门铃在未改动状态是否可用 |
| 2 | `vb-fwcmd.img` | 仅当 ring 成功时才有意义 |
| 3 | `vb-tm.img` / `vb-tm-doorbell.img` | ring 失败但门铃可写时 |
| 4 | `vb-regdump.img` / `vb-reset.img` / `vb-pwrsweep.img` | 兜底诊断 |
"""
if '## 127.' not in s:
    status.write_text(s.rstrip('\n') + '\n' + add, encoding='utf-8')
    print('STATUS section 127 appended')
else:
    print('STATUS 127 already present')

plan = w / 'TEST-PLAN.md'
t = plan.read_text(encoding='utf-8')
old = "### 第 0b 步（若第 0 步成功）：`vb-tm.img`\n\n沿用正确的 0x60 语义、DMA 基址，并补上任务管理列表，跑完整 bring-up。"
new = ("### 第 0b 步（若第 0 步成功）：`vb-fwcmd.img`\n\n"
       "把我们的 NOP 命令写进**固件原有列表**（0xC22F1000 对应内存）再敲门铃，复用驱动的 UTRD 构造；"
       "若 rc=0（命令完成）说明「沿用固件列表」可行，随即改造为正式读根路径。\n\n"
       "### 第 0c 步（若 fwcmd 成功）：`vb-tm.img`\n\n"
       "切回自己的列表，但保留正确寄存器语义 + 任务管理列表，跑完整 bring-up。")
if old in t:
    t = t.replace(old, new, 1)
    plan.write_text(t, encoding='utf-8')
    print('TEST-PLAN updated with the fwcmd step')
else:
    print('TEST-PLAN anchor not found')
PY
grep -c '## 127' "$W/STATUS.md"
echo "STATUS_127_DONE"
