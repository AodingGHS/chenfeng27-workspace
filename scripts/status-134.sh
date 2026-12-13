#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/status-134.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
python3 - <<'PY'
import pathlib
w = pathlib.Path('/mnt/e/新建文件夹 (2)')
status = w / 'STATUS.md'
s = status.read_text(encoding='utf-8')
add = """
## 134. 单一开关候选 + 上游报告定稿（2026-12-12 10:36）

### 134.1 `native-ufs-fix=1`

把需要 boot-arg 的两项修复合成一个开关，便于作为"正式候选"：

```
native-ufs-fix=1  ==  hibexit（关 AHIT + DME_HIBERNATE_EXIT） + tm（UTMRLBA/UTMRLRSR=1）
```

镜像：`C:\\cf\\vb-fix.img`（内核 `1d57bb51483edb75…`，sha256 `eb70d037b9a6947a…`），值守目标。
若成功，最终修复只需把这两个动作无条件并入 `hostBringUp`。

### 134.2 上游报告定稿

[ISSUE-UPSTREAM.md](ISSUE-UPSTREAM.md) 重写为完整报告，包含：

1. **DMA 基址**问题与修复（含真机 dump 证据、十进制参数的坑）；
2. **门铃挂死**的完整现状（寄存器快照、CAP 解码含 `AutoHs=1`）；
3. 按优先级排列的四个候选原因与对应探针；
4. 寄存器表（对照 Linux/FreeBSD/edk2/QEMU 核实）；
5. 本机适配清单（compatible/provider/dma 布局/SMMU 接管/wait=3）；
6. **希望项目确认的三点**：AHIT 交接值、是否有人在 ABL 交接后不重跑 link startup 就能驱动 UTP、
   以及"固件无未完成请求时是否可以不停列表"。

### 134.3 当前镜像优先级

| 顺序 | 镜像 | 说明 |
|---|---|---|
| 1 | `vb-fix.img` | 合并修复候选（**值守目标**）|
| 2 | `vb-hibe2.img` | 若失败，看 AHIT 原值与休眠退出结果 |
| 3 | `vb-pristine.img` | 原始状态快照（不改任何寄存器）|
| 4 | `vb-ring.img` / `vb-fwcmd.img` / `vb-nostop.img` | 停-启序列假设 |
| 5 | `vb-tm.img` / `vb-ls2tm.img` | 任务管理/链路训练假设 |
| 6 | `vb-regdump` / `vb-reset` / `vb-pwrsweep` | 兜底 |
"""
if '## 134.' not in s:
    status.write_text(s.rstrip('\n') + '\n' + add, encoding='utf-8')
    print('STATUS section 134 appended')
else:
    print('STATUS 134 already present')
PY
grep -c '## 134' "$W/STATUS.md"
echo "STATUS_134_DONE"
