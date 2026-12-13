#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/status-121.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
python3 - <<'PY'
import pathlib
w = pathlib.Path('/mnt/e/新建文件夹 (2)')
status = w / 'STATUS.md'
s = status.read_text(encoding='utf-8')
add = """
## 121. 恢复安卓一键包（2026-12-11 22:25）

**文档**：[RESTORE-ANDROID.md](RESTORE-ANDROID.md)

| 文件 | sha256（前 24）| 位置 |
|---|---|---|
| `vendor_boot-stock.img` | `0bf4a80a28ee09168bcc5b99` | `out/restore/`、`C:\\cf\\restore\\` |
| `misc-fixed.img` | `ff2d688bf1f88b2a968b043a` | 同上 |
| `restore-android.ps1` | — | `out/restore/`、`scripts/`、`C:\\cf\\restore\\` |
| `platform-tools/`（fastboot 34.0.5）| — | `C:\\cf\\restore\\` |

一键恢复：

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File "C:\\cf\\restore\\restore-android.ps1"
```

可选 `-PowerOff`（恢复后关机）、`-KeepUserdata`（不格式化 userdata）。

脚本四步：刷回原厂 `vendor_boot_a/_b` → 刷重建的 `misc`（A/B 槽位元数据）→ `erase metadata` +
`fastboot -w` → 重启并等 adb（最多 5 分钟）。

关键经验（已写进文档"常见问题"）：

- 进 recovery 的根因是 **misc 的 `bootloader_control` 被清零**（A/B 槽位元数据），不是 userdata；
- 处理 8.7 GiB 大镜像必须用 **fastboot 34.0.5**（37.x 会 `bad_alloc`）；
- `boot`/`init_boot`/`dtbo`/`vbmeta`/`super` 本项目**从未写入**，无需恢复。
"""
if '## 121. 恢复安卓一键包' not in s:
    status.write_text(s.rstrip('\n') + '\n' + add, encoding='utf-8')
    print('STATUS section 121 appended')
else:
    print('already present')
PY
grep -c '## 121' "$W/STATUS.md"
echo "STATUS_121_DONE"
