#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/status-139.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
python3 - <<'PY'
import pathlib
w = pathlib.Path('/mnt/e/新建文件夹 (2)')
status = w / 'STATUS.md'
s = status.read_text(encoding='utf-8')
add = """
## 139. 链路状态读数镜像：vb-linkinfo（2026-12-12 10:45）

`native-ufs-uic=2` 本来就会读 UniPro 的链路属性，只是此前那次真机运行只记下了 `setcode=2`，
没拿到读回值。用当前内核重建该镜像以便下次一次拿到：

```
NATIVE_UFS uic: setcode=… txgear=…/… rxgear=…/… pwr=…/… hc is=… hcs=…
```

| 读数 | 判读 |
|---|---|
| `txgear/rxgear` = 0 | **链路未训练**（与门铃挂死一致）→ 走 `vb-ls2` / `vb-reset` |
| `txgear/rxgear` ≥ 1 | 链路已训练（如 PWM G1..G7 或 HS-G1..G5）→ 卡点在 UTP 引擎或休眠 |
| `pwr` = 0x02 | 之前观测到的值（PWM G2）|
| 属性返回码 ≠ 0 | 属性 ID 不对，读数不可信 |

镜像：`C:\\cf\\vb-linkinfo.img` = `690b9c15aee0c643…`（参数 `native-ufs-uic=2`）。

### 至此的准备状态

| 假设 | 判定镜像 | 是否就绪 |
|---|---|---|
| 门铃写是否总线级卡死 | `ring2` / `ring3` | ✅ |
| 链路是否训练 | `linkinfo` | ✅ |
| ABL 交接原始状态 | `pristine` | ✅ |
| ABL 命令格式 | `fwdump` | ✅ |
| 自动休眠 | `hibe2` / `hibe` / `fix` | ✅ |
| 停-启序列 | `ring` / `fwcmd` / `nostop` / `nostopls` | ✅ |
| 任务管理列表 / 链路训练 | `tm` / `tm-doorbell` / `linkstart` / `ls2` / `ls2tm` | ✅ |
| 兜底 | `regdump` / `reset` / `pwrsweep` | ✅ |

**结论：在没有真机数据的情况下，可做的准备工作已到上限。**
下一步必须取得设备上的一个数据点（任一镜像的屏幕结果）。
"""
if '## 139.' not in s:
    status.write_text(s.rstrip('\n') + '\n' + add, encoding='utf-8')
    print('STATUS section 139 appended')
else:
    print('STATUS 139 already present')
PY
grep -c '## 139' "$W/STATUS.md"
echo "STATUS_139_DONE"
