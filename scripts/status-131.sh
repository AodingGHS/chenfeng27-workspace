#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/status-131.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
python3 - <<'PY'
import pathlib
w = pathlib.Path('/mnt/e/新建文件夹 (2)')

status = w / 'STATUS.md'
s = status.read_text(encoding='utf-8')
add = """
## 131. 修正 §128 的前提：mu 在这台机器上不使用 UFS（2026-12-12 10:30）

`Platforms/Xiaomi/chenfengPkg/chenfeng.dsc` 只有 14 个组件，**没有任何 UFS 组件**
（`grep -c Ufs` = 0）。所以：

- mu 的 UEFI **不会**初始化或访问 UFS 控制器；
- 控制器交接时的状态**完全来自 ABL**（其请求列表在 `0xC22F1000`，链路已建立 `HCS.DP=1`）；
- 因此 §128 的"EDK2 顺序是可用参考"仍成立（与 Linux `ufshcd` 一致），但**"mu 读过盘"这个说法要撤回**。

### 由此得到的战术修正

链路本来就是通的，**再发一次 `DME_LINKSTARTUP(0x16)` 是多余甚至有害的**（可能打断已建立的链路）。
所以首选实验回到"**完全不改动状态**"：

| 顺序 | 镜像 | 判定 |
|---|---|---|
| 1 | `vb-ring.img` | 对固件原始列表敲门铃：门铃是否可用（**值守目标**）|
| 2 | `vb-fwcmd.img` | 把命令写进固件列表再敲门铃 |
| 3 | `vb-nostop.img` / `vb-nostopls.img` | 只改 UTRLBA 不停列表 |
| 4 | `vb-ls2tm.img` | 仅当怀疑链路已断时才用（会重新训练链路）|
| 5 | `vb-tm.img` / `vb-tm-doorbell.img` | 任务管理列表假设 |
| 6 | `vb-regdump` / `vb-reset` / `vb-pwrsweep` | 兜底 |

值守脚本已改回 `vb-ring.img`。
"""
if '## 131.' not in s:
    status.write_text(s.rstrip('\n') + '\n' + add, encoding='utf-8')
    print('STATUS section 131 appended')
else:
    print('STATUS 131 already present')
PY
grep -c '## 131' "$W/STATUS.md"
echo "STATUS_131_DONE"
