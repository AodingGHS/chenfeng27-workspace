#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/status-133.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
python3 - <<'PY'
import pathlib
w = pathlib.Path('/mnt/e/新建文件夹 (2)')
status = w / 'STATUS.md'
s = status.read_text(encoding='utf-8')
add = """
## 133. 新假设：自动休眠（Auto-Hibernate）挂住了 UTP（2026-12-12 10:33）

从 EDK2 的 `UfsHci.h` 解出 CAP/IS/AHIT 的准确位定义：

| 字段 | 位置 | 我们的值 |
|---|---|---|
| `CAP.Nutrs` | CAP[3:0] | `0xf` → 16 个传输槽 |
| `CAP.Nutmrs` | CAP[18:16] | `0x7` → 8 个任务管理槽 |
| **`CAP.AutoHs`** | **CAP[23]** | **1 ⇒ 支持自动休眠** |
| `CAP.As64` | CAP[24] | 1 ⇒ 支持 64 位寻址 |
| `AHIT` | 0x18（Ahitv[9:0] + Ts[12:10]）| 未知（此前从未打印）|
| `IS.UHXS` | bit5（休眠退出状态）| — |
| `IS.UHES` | bit6（休眠进入状态）| — |
| `IS.ULSS` | bit8（链路启动状态）| — |
| `IS.UCCS` | bit10（UIC 命令完成）| — |

**假设**：ABL 武装了 `AHIT`，在启动到我们提交命令的这几秒里链路进入了 Hibernate；
休眠中的链路不响应 UTP，门铃写入于是挂死。

### 新增探针与镜像

| 参数 | 行为 |
|---|---|
| `native-ufs-hibexit=1` | 读 AHIT → 写 0 关闭自动休眠 → UIC `DME_HIBERNATE_EXIT(0x18)` → 等 `IS.UHXS` → **继续** |
| `native-ufs-hibexit=2` | 同上但 panic 打印 `ahitBefore/code/is/uhxs/loops/hcs` |
| `native-ufs-pristine=1` | 快照扩展到 `ahit/pid/mid/nutrs/nutmrs/autohs/as64` |

镜像（内核 `436b6200…` 之后的新内核）：

- `C:\\cf\\vb-hibe.img` = `3e17f5f0f83e976a…` ← **值守目标**（直接尝试修复并继续）
- `C:\\cf\\vb-hibe2.img` = `7f43641456bc2ec5…`（只看休眠退出结果）
- `C:\\cf\\vb-pristine.img` = `e56a9753ead6e9ca…`（原始状态快照，含 AHIT 是否被武装）

### 判读

- `vb-hibe` 若跑过首条命令 ⇒ 自动休眠就是根因，把"关 AHIT + hibernate exit"并入正式 bring-up 即可；
- `vb-hibe2` 看 `ahitBefore ≠ 0`（被武装过）与 `uhxs`（退出是否成功）；
- `vb-pristine` 的 `ahit` 值可直接确认假设（0 = 未武装）。
"""
if '## 133.' not in s:
    status.write_text(s.rstrip('\n') + '\n' + add, encoding='utf-8')
    print('STATUS section 133 appended')
else:
    print('STATUS 133 already present')
PY
grep -c '## 133' "$W/STATUS.md"
echo "STATUS_133_DONE"
