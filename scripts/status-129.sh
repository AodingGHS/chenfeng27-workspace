#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/status-129.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
python3 - <<'PY'
import pathlib
w = pathlib.Path('/mnt/e/新建文件夹 (2)')
status = w / 'STATUS.md'
s = status.read_text(encoding='utf-8')
add = """
## 129. 完整候选：link startup + 任务管理列表（2026-12-12 10:26）

把 EDK2 相对本驱动缺失的两步合成到一个镜像里（两者都是 boot-arg 探针，已在同一内核中）：

```
native-ufs-linkstart=2   # UIC DME_LINKSTARTUP(0x16) + 等 IS.ULSS，然后继续
native-ufs-tm=1          # UTMRLBA/UTMRLBAU + UTMRLRSR(0x80)=1
```

执行顺序（`hostBringUp` 内）：`hostStartQueue` → linkstart → tm → … → `hostNop()`。

镜像（内核 `f3866e7d…`）：`C:\\cf\\vb-ls2tm.img` = `7879d52fae599bc7…`，值守脚本目标已切换。

### 若仍彩条，下一步的备选

1. `vb-linkstart.img`：只看 link startup 的真实返回码与 ULSS 位；
2. `vb-ring.img`：完全不碰列表，直接对固件槽 0 敲门铃（判定门铃是否在"未改动"状态可用）；
3. `vb-fwcmd.img`：把命令写进固件列表再敲门铃；
4. 新的候选思路：`native-ufs-nostop=1`——不执行 stop（UTRLRSR=0），直接改 UTRLBA 后敲门铃
   （违反规范但可验证控制器是否只在"停-启"后失效）。

### 目前对"门铃写挂死"的假设排序

| 排序 | 假设 | 对应探针 |
|---|---|---|
| 1 | 链路从未训练（用了 0x07 而非 0x16）| `vb-ls2` / `vb-ls2tm` |
| 2 | 缺少任务管理列表（UTMRLRSR=0）| `vb-tm` / `vb-ls2tm` |
| 3 | stop/start 序列使控制器失效 | `vb-ring` / `vb-fwcmd` |
| 4 | 控制器/PHY 需要复位或重新上电 | `vb-reset` / `vb-pwrsweep` |
"""
if '## 129.' not in s:
    status.write_text(s.rstrip('\n') + '\n' + add, encoding='utf-8')
    print('STATUS section 129 appended')
else:
    print('STATUS 129 already present')
PY
grep -c '## 129' "$W/STATUS.md"
echo "STATUS_129_DONE"
