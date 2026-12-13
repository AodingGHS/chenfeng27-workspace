#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/status-137.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
python3 - <<'PY'
import pathlib
w = pathlib.Path('/mnt/e/新建文件夹 (2)')

status = w / 'STATUS.md'
s = status.read_text(encoding='utf-8')
add = """
## 137. 更细的门铃探针（ring=2/3）：区分"写没返回"与"屏障没返回"（2026-12-12 10:41）

复盘发现旧的 `ring=1` 有一个解释漏洞：`write(0x58)` 之后紧跟 `dsb sy` 再 panic，
**如果挂的是 dsb（等待写被确认）而不是写本身**，屏幕同样是彩条，结论会被误判。

新增两种模式（都不设 dsb、不做轮询）：

| 参数 | 行为 | 判读 |
|---|---|---|
| `native-ufs-ring=2` | 写门铃 → **立即读一次 0x58** → panic 打印 `db` | `db=0` ⇒ 写被接受且控制器已取走请求；`db=1` ⇒ 写返回但请求尚未取走；**彩条** ⇒ 写之后的读就挂住，总线级卡死确认 |
| `native-ufs-ring=3` | 写门铃 → **立即读一次 0x20（IS）** → panic 打印 `is` | 能返回 ⇒ 中断状态可读；彩条 ⇒ 读 IS 挂住 |

镜像（内核 `a5d1c0f2` 之后的当前内核）：

- `C:\\cf\\vb-ring2.img` = `7de49b1528e362da…`
- `C:\\cf\\vb-ring3.img` = `b938b54bc44d3d7b…`
- `C:\\cf\\vb-ring.img` = `c0f91ee3c7f99ea2…`（旧模式保留对照）

这三张是**成本最低、信息量最大**的一手实验：只要一次开机就能判定门铃写入到底是不是总线级卡死。
"""
if '## 137.' not in s:
    status.write_text(s.rstrip('\n') + '\n' + add, encoding='utf-8')
    print('STATUS section 137 appended')
else:
    print('STATUS 137 already present')

plan = w / 'TEST-PLAN.md'
t = plan.read_text(encoding='utf-8')
old = "## 第 0 步（值守脚本当前目标）：`vb-ring.img`  ← 最根本的一次判定"
new = ("## 第 0 步（最先做）：`vb-ring2.img` / `vb-ring3.img` ← 最根本的一次判定\n\n"
       "写门铃后**不设 dsb**、只读一次寄存器就 panic：\n\n"
       "| 屏幕 | 结论 |\n|---|---|\n"
       "| `ring2: db=0` | 写被接受、控制器已取走请求 ⇒ 卡点不在写，改查轮询/中断路径 |\n"
       "| `ring2: db=1` | 写返回但请求未取走 ⇒ 控制器不处理该 UTRD |\n"
       "| 彩条 | 写+读即挂死 ⇒ **总线级卡死确认**，转复位/PWRMODE 路线 |\n\n"
       "## 第 0a 步：`vb-ring.img`（旧模式，带 dsb 对照）")
if old in t:
    t = t.replace(old, new, 1)
    plan.write_text(t, encoding='utf-8')
    print('TEST-PLAN updated with ring2/3')
else:
    print('TEST-PLAN anchor not found')

hand = w / 'HANDOVER.md'
h = hand.read_text(encoding='utf-8')
old = "| 5 | `vb-ring.img` | `ring=1` | 不碰列表直接敲门铃：可用 ⇒ 是我们的 stop/start 破坏状态 |"
new = ("| 5 | `vb-ring2.img` / `vb-ring3.img` | `ring=2` / `ring=3` | **最快的定性实验**：写门铃后不设 dsb 只读一次；"
       "`db=0` ⇒ 写没问题；彩条 ⇒ 总线级卡死 |\n"
       "| 5b | `vb-ring.img` | `ring=1` | 旧模式（带 dsb）对照 |")
if old in h:
    h = h.replace(old, new, 1)
    hand.write_text(h, encoding='utf-8')
    print('HANDOVER updated with ring2/3')
else:
    print('HANDOVER anchor not found')
PY
grep -c '## 137' "$W/STATUS.md"
echo "STATUS_137_DONE"
