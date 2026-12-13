#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/status-125.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
python3 - <<'PY'
import pathlib
w = pathlib.Path('/mnt/e/新建文件夹 (2)')
status = w / 'STATUS.md'
s = status.read_text(encoding='utf-8')
add = """
## 125. 新假设：任务管理列表未配置（2026-12-12 10:12）

对照 Linux `ufshcd_make_hba_operational()`，它在第一次敲门铃之前**一定**会配置两个列表：

```
UTRLBA/U  <- 传输请求列表；UTRLRSR(0x60)=1
UTMRLBA/U <- 任务管理列表(0x70/0x74)；UTMRLRSR(0x80)=1
```

而本驱动从未写过 `0x70/0x74/0x80`。新增探针（boot-arg 切换）：

| 参数 | 行为 |
|---|---|
| `native-ufs-tm=1` | 用 region A 的 1 KiB 空洞作任务管理列表，写 UTMRLBA/U 并置 UTMRLRSR=1，然后继续 submit |
| `native-ufs-tm=2` | 同上，但立刻 panic 打印 `utmrba/utmrlrsr/hcs`（不敲门铃，安全）|

镜像（内核 `d8ce9cef…`）：

- `C:\\cf\\vb-tm.img` = `d77caccd7bbd2523…`（tm=1，主实验）
- `C:\\cf\\vb-tmdump.img` = `30a5aa851ad1289b…`（tm=2，只看寄存器）

### 自动值守

`scripts/watch-fastboot.ps1`（日志 `C:\\cf\\watch-fastboot.log`）正在后台运行：设备一旦进入
fastboot 就自动刷 `vb-tm.img` 并启动；若设备一直不在线，10 小时后退出。不会干扰正在跑安卓的设备。

### 离线预检结论（已确认真实有效）

- `userdata.img` 的 SHNGROOT 清单与两个窗口（OS 5.66 GiB / SystemOS 3.08 GiB）完全符合
  `RootLayout.h` 的校验规则 ⇒ UTP 一通即可进入根挂载。
- 构建链已修复（6 处），内核与 payload 均可稳定重建。
"""
if '## 125. 新假设' not in s:
    status.write_text(s.rstrip('\n') + '\n' + add, encoding='utf-8')
    print('STATUS section 125 appended')
else:
    print('already present')
PY
grep -c '## 125' "$W/STATUS.md"
echo "STATUS_125_DONE"
