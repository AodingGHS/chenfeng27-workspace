#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/status-126.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
python3 - <<'PY'
import pathlib
w = pathlib.Path('/mnt/e/新建文件夹 (2)')
status = w / 'STATUS.md'
s = status.read_text(encoding='utf-8')
add = """
## 126. 最小侵入实验：对固件原有列表敲门铃（2026-12-12 10:15）

前面的所有提交都经过 `hostStopQueue()`（UTRLRSR=0）→ 改 UTRLBA → `hostStartQueue()`（UTRLRSR=1）。
如果控制器不允许这种"停-改-启"（或 stop 之后内部状态失效），门铃就会挂死——这与现象相符。

新增 `native-ufs-ring=1`：**完全不碰列表状态**，直接对固件槽 0 敲一次门铃（0x58 的 bit0），
用纯 IODelay 有界轮询（2000×100µs），然后 panic 打印：

```
NATIVE_UFS ring: dbBefore=<敲门铃前> db=<轮询后> is=… loops=…
ba=<固件UTRLBA> <upper> utrlsr=<0x60读回> hcs=…
```

判读：

| 结果 | 含义 | 下一步 |
|---|---|---|
| `db=0`（门铃位被控制器清掉） | 门铃在"未改动"状态可用 ⇒ **是我们的 stop/start 破坏了状态** | 实现"沿用固件列表"路径：把命令写进 `0xC22F1000` 对应的内存再敲门铃 |
| `db=1 loops=2000` | 写返回但命令不处理 | 固件 UTRD 内容不适用，需重写列表内容 |
| 彩条 | 门铃写本身在任何状态都挂死 | 硬件级，转向复位（`vb-reset`）与 PWRMODE 扫描（`vb-pwrsweep`）|

镜像：`C:\\cf\\vb-ring.img`（内核 `4ed37b5d…`，sha256 `d31299285d5d693f…`）。
值守脚本已改为目标该镜像，日志 `C:\\cf\\watch-fastboot.log`。

测试计划见 [TEST-PLAN.md](TEST-PLAN.md)（已按新顺序重排：ring → tm → regdump → reset → pwrsweep）。
"""
if '## 126. 最小侵入实验' not in s:
    status.write_text(s.rstrip('\n') + '\n' + add, encoding='utf-8')
    print('STATUS section 126 appended')
else:
    print('already present')
PY
grep -c '## 126' "$W/STATUS.md"
echo "STATUS_126_DONE"
