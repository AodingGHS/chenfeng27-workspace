#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/images-active.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
python3 - <<'PY'
import hashlib, pathlib

cf = pathlib.Path('/mnt/c/cf')
ACTIVE = [
    ('ring2', '写门铃后立即读门铃（无 dsb）——最快的定性实验'),
    ('ring3', '写门铃后立即读 IS（无 dsb）'),
    ('ring', '写门铃 + dsb + 轮询（旧模式对照）'),
    ('pristine', '任何写操作之前的原始寄存器快照（含 AHIT）'),
    ('fwdump', '转储 ABL 的 UTRD / UCD'),
    ('hibe2', '关自动休眠 + 休眠退出，打印 ahit/uhxs'),
    ('hibe', '关自动休眠 + 休眠退出后继续跑完整路径'),
    ('fix', '合并修复候选：hibexit + 任务管理列表'),
    ('fwcmd', '把命令写进固件列表再敲门铃'),
    ('nostop', '不停列表，只改 UTRLBA'),
    ('nostopls', 'nostop + linkstart + tm'),
    ('tm', '任务管理列表（UTMRLRSR=1）'),
    ('tm-doorbell', '任务管理列表 + 门铃探针'),
    ('linkstart', 'UIC link startup(0x16) 结果码与 ULSS'),
    ('ls2', 'link startup 后继续'),
    ('ls2tm', 'linkstart + tm'),
    ('regdump', '提交前全量寄存器'),
    ('reset', '控制器复位（HCE↓ → UFSHCR → HCE↑）后重试'),
    ('pwrsweep', 'PA_PWRMODE 取值扫描'),
]

def sha(p):
    h = hashlib.sha256()
    with p.open('rb') as f:
        for chunk in iter(lambda: f.read(1 << 20), b''):
            h.update(chunk)
    return h.hexdigest()

lines = ['# 当前可刷镜像（C:\\cf\\）', '',
         '由 `scripts/image-index.sh` 生成；`out/vendor_boot-chenfeng-ipad-<name>.img` 与 `C:\\cf\\vb-<name>.img` 哈希一致。',
         '', '| 镜像 | sha256 | 说明 |', '|---|---|---|']
missing = []
for name, desc in ACTIVE:
    p = cf / f'vb-{name}.img'
    if not p.exists():
        missing.append(name)
        lines.append(f'| `vb-{name}.img` | — | {desc}（**缺失**）|')
        continue
    lines.append(f'| `vb-{name}.img` | `{sha(p)}` | {desc} |')
pathlib.Path('/mnt/e/新建文件夹 (2)/IMAGES.md').write_text('\n'.join(lines) + '\n', encoding='utf-8')
print('active images:', len(ACTIVE) - len(missing), '/', len(ACTIVE))
if missing:
    print('missing:', ', '.join(missing))
PY
head -8 "$W/IMAGES.md"
echo "IMAGES_ACTIVE_DONE"
