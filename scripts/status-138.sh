#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/status-138.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
python3 - <<'PY'
import pathlib
w = pathlib.Path('/mnt/e/新建文件夹 (2)')
status = w / 'STATUS.md'
s = status.read_text(encoding='utf-8')
add = """
## 138. 交付物完整性校验（2026-12-12 10:43）

生成 [IMAGES.md](IMAGES.md)：19 张**当前可用**镜像的 sha256 索引，并校验
`out/vendor_boot-chenfeng-ipad-<name>.img` 与 `C:\\cf\\vb-<name>.img` 哈希一致。

结果：**19/19 全部匹配**，无缺失。索引脚本 `scripts/image-index.sh`（全量）与
`scripts/images-active.sh`（仅当前集合）。

历史镜像（`out/` 里另有 100 余张前几天的实验镜像）未纳入索引，不影响当前流程。

### 当前交付物清单

| 类别 | 文件 |
|---|---|
| 日志 | [STATUS.md](STATUS.md)（§117–§138 为 UFS 攻坚）|
| 复查/审计 | [REVIEW.md](REVIEW.md)、[chenfeng-ufs.patch](chenfeng-ufs.patch) |
| 分析 | [ANALYSIS.md](ANALYSIS.md)、[ALTERNATIVES.md](ALTERNATIVES.md) |
| 上游报告 | [ISSUE-UPSTREAM.md](ISSUE-UPSTREAM.md) |
| 操作 | [HANDOVER.md](HANDOVER.md)、[TEST-PLAN.md](TEST-PLAN.md)、[IMAGES.md](IMAGES.md) |
| 恢复 | [RESTORE-ANDROID.md](RESTORE-ANDROID.md) + `C:\\cf\\restore\\` |
"""
if '## 138.' not in s:
    status.write_text(s.rstrip('\n') + '\n' + add, encoding='utf-8')
    print('STATUS section 138 appended')
else:
    print('STATUS 138 already present')
PY
grep -c '## 138' "$W/STATUS.md"
echo "STATUS_138_DONE"
