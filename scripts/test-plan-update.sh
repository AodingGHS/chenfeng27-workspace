#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/test-plan-update.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
python3 - <<'PY'
import pathlib
w = pathlib.Path('/mnt/e/新建文件夹 (2)')
p = w / 'TEST-PLAN.md'
t = p.read_text(encoding='utf-8')

new_first = """# 真机测试计划（UTP 攻克）

所有镜像都在 `C:\\cf\\`，用 `scripts/run-image.ps1` 或 `scripts/watch-fastboot.ps1` 刷入。
每次开机流程：长按电源+音量下进 fastboot → 刷镜像 → `fastboot boot C:\\cf\\uefi.img` → **拍屏幕**。

## 第 0 步（值守脚本当前目标）：`vb-ring.img`  ← 最根本的一次判定

**做法**：完全不碰固件的列表状态（不 stop、不改 UTRLBA/UTRLRSR），直接对固件槽 0 敲一次门铃，
用纯 `IODelay` 有界轮询，然后 panic 打印结果。

| 屏幕 | 结论 | 下一步 |
|---|---|---|
| `NATIVE_UFS ring: dbBefore=… db=0 is=… loops=…` | **门铃在"未改动"状态下可用** | 说明是我们的 stop/start 破坏了状态 → 改用"沿用固件列表"方案（第 0b 步）|
| `ring: db=1 … loops=2000` | 门铃写返回但命令没被处理 | 控制器不接受该 UTRD → 需要重写固件列表内容 |
| 彩条 | **门铃写本身在任何状态下都挂死** | 硬件/固件级问题，转第 2–4 步（复位/扫描）|

### 第 0b 步（若第 0 步成功）：`vb-tm.img`

沿用正确的 0x60 语义、DMA 基址，并补上任务管理列表，跑完整 bring-up。

## 第 1 步：`vb-tm-doorbell.img`

**假设**：驱动从未配置任务管理列表（`UTMRLBA 0x70` + `UTMRLRSR 0x80`），Linux 在第一次敲门铃前必配。

| 屏幕 | 结论 | 下一步 |
|---|---|---|
| `NATIVE_UFS doorbell: write returned` | **TM 配置解开了门铃挂死** | 刷 `vb-tm.img` 跑完整路径 |
| 彩条 | TM 不是原因 | 进第 2 步 |

"""
marker = '# 真机测试计划（UTP 攻克）\n'
if marker in t:
    head, tail = t.split(marker, 1)
    # drop the old preamble and the old first section up to the regdump section
    idx = tail.find('## 第 2 步')
    tail = tail[idx:] if idx >= 0 else tail
    t = new_first + tail
else:
    t = new_first + t
p.write_text(t, encoding='utf-8')
print('TEST-PLAN.md updated:', len(t.splitlines()), 'lines')
PY
head -12 "$W/TEST-PLAN.md"
echo "TEST_PLAN_UPDATE_DONE"
