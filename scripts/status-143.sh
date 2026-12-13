#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/status-143.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
python3 - <<'PY'
import pathlib
w = pathlib.Path('/mnt/e/新建文件夹 (2)')
status = w / 'STATUS.md'
s = status.read_text(encoding='utf-8')
add = """
## 143. 恢复安卓 + 复查（2026-12-12 19:56）

### 恢复

`restore-android.ps1` 执行成功：原厂 `vendor_boot_a/_b`、重建的 `misc`、`erase metadata`、
`fastboot -w`（`format successful`）、重启。**但 8 分钟后 adb/fastboot 仍无设备**——与上次一样，
它可能停在 recovery（需在屏幕上选"重启到系统"）或仍在首次开机。需要人看一眼屏幕。

### 复查文档

新增 [REVIEW2.md](REVIEW2.md)（78 行）：

| 维度 | 结论 |
|---|---|
| 代码差异 | `NativeUfs.cpp` +766/−18；另有 5 个头文件小改；新增 29 个 boot-arg（上游仅 6 个）|
| 分类 | A 本机适配 4 个、B 已验证修复候选 5 个、C 诊断脚手架 20 个 |
| 流程对照 | 最大偏差是**自写 `build-native-ufs.sh` + permissive VerifiedRoot 桩**，不是上游的 `component:ShengUfs` + `build-sheng-source-storage.py` |
| 其他偏差 | `board.toml` 的 `first_lba = 0` 为占位值；额外刷了 `misc` 设 BCB `boot-fastboot`（调试便利，非上游流程）|
| 符合文档 | payload 放 `vendor_boot` 的 ramdisk、`unixnu build userdata --ipsw`、`fastboot flash userdata` + `fastboot boot` |

### 今天真机暴露的真正问题（已修）

`adopt` 模式下 `slot.ucd` 指针错误导致 `hostIssue` 崩溃（`ldrb [x11,x10]`，far 末位 004）。
已改为在 adopt 模式**显式重设全部槽位指针**（utrd 指向固件页；ucd/ucdPhys/data/dataPhys 指向我们自己的 DMA 缓冲）。
新内核 `b5ec975e1571efe7…`，镜像 `C:\\cf\\vb-adoptaddr.img` = `97444cdc7d90638e…`（待下次测试）。

### 暂停状态

真机测试暂停；值守脚本未启动。下次继续时按 REVIEW2.md §5 的顺序：先验证 adopt 的指针修复，再谈上游化。
"""
if '## 143.' not in s:
    status.write_text(s.rstrip('\n') + '\n' + add, encoding='utf-8')
    print('STATUS section 143 appended')
else:
    print('STATUS 143 already present')
PY
grep -c '## 143' "$W/STATUS.md"
echo "STATUS_143_DONE"
