#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/status-140.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
python3 - <<'PY'
import pathlib
w = pathlib.Path('/mnt/e/新建文件夹 (2)')
status = w / 'STATUS.md'
s = status.read_text(encoding='utf-8')
add = """
## 140. 真机进展：门铃写与读都不挂死（2026-12-12 18:25）

值守脚本 18:24 抓到设备并自动刷入 `vb-ring2.img`。真机结果：**`db=1`**。

含义（重要修正）：

- 写 `UTRLDBR(0x58)` **返回了**，随后读 `0x58` 也**返回了**（值为 1）；
- 所以此前"门铃写即挂死总线"的结论**不成立**——挂死发生在别处；
- 对比探针差异：`ring=2` 只读 0x58（正常）；`ring=1` 循环里同时读 **0x20(IS)**（彩条）
  ⇒ 嫌疑集中在**读 `IS`（0x20）**或写后 `dsb` 的路径。

### 新增探针

| 参数 | 行为 |
|---|---|
| `native-ufs-ring=4` | 写门铃后每 1 ms 只读 0x58（最多 20 次）：看位是否被控制器清掉 |
| `native-ufs-ring=5` | 写门铃 → 等 2 ms → **只读一次 0x20**：若挂死即证明"读 IS 会挂" |
| **`native-ufs-ring=6`** | 把 NOP 描述符写进固件列表、`dword2=0x0f` 哨兵，敲门铃后**只在内存里轮询 OCS**（不读任何 MMIO），最后打印 `ocs/loops/db` |

`ring=6` 是最有价值的一张：**完全绕开 IS 读**，直接告诉我们命令到底完成没有。

镜像（内核 `2b11e6cf…` / ring6 版）：

- `C:\\cf\\vb-ring6.img` = `333489ad8b9be841…`
- `C:\\cf\\vb-ring5.img` = `0a4b554d0b6fb5a4…`
- `C:\\cf\\vb-ring4.img` = `c1a2ed1191ca5ba8…`

### 下一步

手机重新进 fastboot 后刷 `vb-ring6.img`：
- `ocs=00` ⇒ **命令完成**，读 IS 是唯一障碍 ⇒ 改用内存轮询驱动整条 UTP 路径；
- `ocs=0f loops=500` ⇒ 命令未完成，控制器没处理 ⇒ 转 `fwdump` 对照命令格式；
- 彩条 ⇒ 连内存轮询也挂（说明是写门铃后某个异步事件），需 `pristine` 快照。
"""
if '## 140.' not in s:
    status.write_text(s.rstrip('\n') + '\n' + add, encoding='utf-8')
    print('STATUS section 140 appended')
else:
    print('STATUS 140 already present')
PY
grep -c '## 140' "$W/STATUS.md"
echo "STATUS_140_DONE"
