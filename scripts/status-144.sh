#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/status-144.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
python3 - <<'PY'
import hashlib, pathlib
w = pathlib.Path('/mnt/e/新建文件夹 (2)')

# ---------- STATUS §144 ----------
status = w / 'STATUS.md'
s = status.read_text(encoding='utf-8')
add = """
## 144. 阶段总结与交接（2026-12-12 23:40）

完整交接见 **[HANDOVER.md](HANDOVER.md)**（101 行，含下一步与镜像哈希）。

### 今天取得的实质进展

| # | 成果 | 证据 |
|---|---|---|
| 1 | **根因定位**：`hostStopQueue()` 清 `UTRLRSR=0` 之后，下一次 `UTRLDBR` 写入永久挂死寄存器接口 | `ring2`(停前敲门铃)=正常 / `stage1`(停后不敲)=正常 / `stage2`·全部完整提交(停后敲)=挂死 |
| 2 | **DMA 基址**修复（内核物理 = 设备地址 + 0x800000000，参数须十进制）| 真机 dump `segment=8CBEC9000` vs 固件 `C22F1000` |
| 3 | **定时器不可靠**得到解释与绕过（计数式上界 `pollcap`）| `noispanic` 数分钟无超时；`IOSleep` 不返回 |
| 4 | **adopt 路径越过门铃**（不 stop/start，用固件列表页）| 由"彩条挂死"变为可定位的 data abort（`hostIssue` 读 `slot.ucd`）|
| 5 | 该崩溃的**指针 bug 已修**（adopt 模式显式重设全部槽位指针）| 内核 `b5ec975e…`，镜像 `vb-adoptaddr.img` |
| 6 | 复查与流程对照完成 | [REVIEW2.md](REVIEW2.md)：6 个文件差异、29 个 boot-arg，最大偏差是自写构建脚本 + permissive 桩 |
| 7 | 安卓已恢复 | 原厂 vendor_boot 双槽 + 修复的 misc + userdata 格式化（`format successful`）|

### 设备状态

最后一次检查（23:40）USB 无设备：可能停在 recovery（屏幕选「重启到系统」）或已关机。
恢复包在 `C:\\cf\\restore\\`，一条命令可用。

### 下一步

见 HANDOVER.md §三：先确认安卓 → 刷 `vb-adoptaddr.img` 验证 adopt 修复 → UTP 通后进根挂载。
"""
if '## 144.' not in s:
    status.write_text(s.rstrip('\n') + '\n' + add, encoding='utf-8')
    print('STATUS section 144 appended')
else:
    print('STATUS 144 already present')

# ---------- IMAGES.md ----------
cf = pathlib.Path('/mnt/c/cf')
def sha(name):
    p = cf / name
    if not p.exists():
        return '—'
    h = hashlib.sha256()
    with p.open('rb') as f:
        for chunk in iter(lambda: f.read(1 << 20), b''):
            h.update(chunk)
    return h.hexdigest()

active = [
    ('adoptaddr', '**下一步首选**：adopt + nois + panic（含指针修复）'),
    ('adoptinfo', 'adopt 模式指针快照'),
    ('fwcmd',     '固件列表 + 驱动完整 hostNop'),
    ('ring6',     '固件列表 + 内存 OCS 轮询'),
    ('nostop',    '不 stop，但改 UTRLBA'),
    ('nostopls',  'nostop + linkstart + tm'),
    ('pristine',  '任何写之前的原始寄存器快照'),
    ('timer',     '直接测定时器是否前进'),
    ('hibe2',     '自动休眠退出结果'),
    ('tm',        '任务管理列表'),
    ('fix',       '合并修复候选'),
    ('regdump',   '提交前全量寄存器'),
    ('reset',     '控制器复位后重试'),
    ('pwrsweep',  'PA_PWRMODE 扫描'),
    ('ring2',     '写门铃 + 读一次门铃（无 dsb）'),
    ('ring3',     '写门铃 + 读一次 IS'),
    ('stage1',    '只准备描述符（不敲门铃）'),
    ('stage2',    '准备 + 敲门铃'),
]
lines = ['# 可刷镜像（C:\\cf\\）', '',
         '| 镜像 | sha256 | 说明 |', '|---|---|---|']
for name, desc in active:
    lines.append(f'| `vb-{name}.img` | `{sha(f"vb-{name}.img")}` | {desc} |')
lines += ['', '恢复包：`C:\\cf\\restore\\`（原厂 vendor_boot、misc-fixed、脚本、platform-tools 34.0.5）。']
(w / 'IMAGES.md').write_text('\n'.join(lines) + '\n', encoding='utf-8')
print('IMAGES.md refreshed with', len(active), 'entries')
PY
grep -c '## 144' "$W/STATUS.md"
head -6 "$W/IMAGES.md"
echo "STATUS_144_DONE"
