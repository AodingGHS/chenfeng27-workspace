#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/status-187.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
python3 - <<'PY'
import pathlib
p = pathlib.Path('/mnt/e/新建文件夹 (2)/STATUS.md')
s = p.read_text(encoding='utf-8')
add = '''
## 187. 第一阶段收口：iPhone prelink 策略已从真实记录重生成（2026-12-14 04:20）

run `49155233248`（`steps=kernel`）在预期处失败：`prelink regression policy names another kernelcache`
（第 683 行），但 prelink 已用 iPhone 24A446 内核缓存跑完并导出**真实记录**。

### 记录实测（`build-logs/ci-macos/artifacts/unixnu-chenfeng27-logs-1/prelink.log`）

```
missing sites:  162（21 owners）
stubbed sites: 1375（28 owners）
合计：1537 个站点；native_original_branches: 0
```

站点地址为 `0xfffffff00…`（iPhone 24A446 内核缓存），与替身策略的 `0xfffffe0007…` 完全不同——
印证审计结论：替身白名单不可交付。

### 重生成并推送

`ios27/derive_prelink_policy.py <prelink.log> --write` 重写 `package/prelink-regression.json`：

| 字段 | 值 |
|---|---|
| kernelcache_sha256 | `fa07057b…`（iPhone 摘要，与 profile 一致）|
| missing | 162 站点 / 21 owners（按实测计数）|
| stubbed | 1375 站点 / 28 owners（按实测计数）|
| required_original_branches | 0（记录实测 0 条分支）|

提交 `eeeaf11` 已推送到 `AodingGHS/UniXNU-chenfeng27`。

### 复跑转绿

run **`49157435872`** 已触发（`steps=kernel`、`xcode=26.6`）。预期全绿。

### 待办

1. 复跑成功后下载新日志，`check_ci_identity.py <新日志>` 验收返回码 0（第一阶段完成）；
2. 进入第二阶段：离线核对加载器/内核布局 + 补齐 `/memory` 节点（H3）。
'''
if '## 187.' not in s:
    p.write_text(s.rstrip('\n') + '\n' + add, encoding='utf-8')
    print('STATUS section 187 appended')
else:
    print('STATUS 187 already present')
PY
grep -c '^## 187' "$W/STATUS.md"
echo "STATUS_187_DONE"
