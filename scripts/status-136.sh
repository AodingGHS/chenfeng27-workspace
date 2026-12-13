#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/status-136.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
python3 - <<'PY'
import pathlib
w = pathlib.Path('/mnt/e/新建文件夹 (2)')
status = w / 'STATUS.md'
s = status.read_text(encoding='utf-8')
add = """
## 136. 交接文档（2026-12-12 10:46）

新增 [HANDOVER.md](HANDOVER.md)：一页纸说明「现在刷哪张、屏幕看到什么代表什么、怎么恢复安卓」。

### QEMU 路线评估

QEMU 在这台机器上可用（`/usr/bin/qemu-system-aarch64`，项目也有 `scripts/qemu-entry/` 全套探针），
但**无法验证我们这条根路径**：`findRootLayout`/窗口发布都在 UFS 驱动里，QEMU 的块设备是
`NativeVirtioBlock`，走的是另一套代码。要验证必须把根逻辑搬到 virtio 驱动里，投入产出比低，
故不作为当前方向。

### 阶段小结

| 维度 | 状态 |
|---|---|
| iOS 根镜像 | ✅ 已刷入并离线校验（SHNGROOT v1、OS 5.66 GiB、SystemOS 3.08 GiB）|
| 构建链 | ✅ 稳定重建（内核 + payload）|
| 驱动正确性 | ✅ 8 个 bug 修复，与上游差异全部有据可查 |
| 门铃挂死 | ⏳ 四个候选 + 一个合并候选全部就绪 |
| 替代路径 | ❌ 已证伪（无 UFS 即无根）|
| 上游报告 | ✅ 定稿 |
| 恢复安卓 | ✅ 一键包 |
"""
if '## 136.' not in s:
    status.write_text(s.rstrip('\n') + '\n' + add, encoding='utf-8')
    print('STATUS section 136 appended')
else:
    print('STATUS 136 already present')
PY
grep -c '## 136' "$W/STATUS.md"
echo "STATUS_136_DONE"
