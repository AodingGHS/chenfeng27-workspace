#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/image-index.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
python3 - <<'PY'
import hashlib, pathlib

out = pathlib.Path('/mnt/e/新建文件夹 (2)/out')
cf  = pathlib.Path('/mnt/c/cf')

def sha(p):
    h = hashlib.sha256()
    with p.open('rb') as f:
        for chunk in iter(lambda: f.read(1 << 20), b''):
            h.update(chunk)
    return h.hexdigest()

rows = []
for src in sorted(out.glob('vendor_boot-chenfeng-ipad-*.img')):
    name = src.name.replace('vendor_boot-chenfeng-ipad-', '').replace('.img', '')
    staged = cf / f'vb-{name}.img'
    a = sha(src)
    b = sha(staged) if staged.exists() else ''
    rows.append((name, src.stat().st_size, a, 'match' if a == b else ('MISSING' if not b else 'DIFF')))

print(f'{"image":<12} {"bytes":>10}  {"sha256":<16} staged')
for name, size, digest, state in rows:
    print(f'{name:<12} {size:>10}  {digest[:16]:<16} {state}')

lines = ['# 可刷镜像索引（C:\\cf\\）', '',
         '| 镜像 | 大小 | sha256 | 说明 |', '|---|---|---|---|']
desc = {
    'ring2': '写门铃后立即读门铃（无 dsb）——最快的定性实验',
    'ring3': '写门铃后立即读 IS',
    'ring': '写门铃 + dsb + 轮询（旧模式对照）',
    'pristine': '任何写操作之前的原始寄存器快照',
    'fwdump': '转储 ABL 的 UTRD/UCD',
    'hibe': '关自动休眠 + 休眠退出后继续',
    'hibe2': '同上但 panic 打印 ahit/uhxs',
    'fix': '合并修复候选（hibexit + 任务管理列表）',
    'fwcmd': '把命令写进固件列表再敲门铃',
    'nostop': '不停列表，只改 UTRLBA',
    'nostopls': 'nostop + linkstart + tm',
    'tm': '任务管理列表',
    'tm-doorbell': 'tm + 门铃探针',
    'ls2': 'link startup 后继续',
    'ls2tm': 'linkstart + tm',
    'linkstart': 'link startup 结果码与 ULSS',
    'regdump': '提交前全量寄存器',
    'reset': '控制器复位后重试',
    'pwrsweep': 'PA_PWRMODE 取值扫描',
    'smmudump': 'SMMU 状态转储',
    'wait3': '纯 IODelay 轮询',
    'dh': '',
}
for name, size, digest, state in rows:
    lines.append(f'| `vb-{name}.img` | {size} | `{digest}` | {desc.get(name, "")} |')
pathlib.Path('/mnt/e/新建文件夹 (2)/IMAGES.md').write_text('\n'.join(lines) + '\n', encoding='utf-8')
print()
print('IMAGES.md written with', len(rows), 'entries')
PY
echo "IMAGE_INDEX_DONE"
