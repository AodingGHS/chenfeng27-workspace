#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/status-186.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
python3 - <<'PY'
import pathlib
p = pathlib.Path('/mnt/e/新建文件夹 (2)/STATUS.md')
s = p.read_text(encoding='utf-8')
add = '''
## 186. 四步走第一阶段：3 个前置项完成 + 目标构建进行中（2026-12-14 04:10）

按外部建议的「先锁定 iPhone 目标构建 → 打通内存/ADT → 攻 UFS/显示 → 工程收尾」四步走推进。

### 第一阶段前置项（全部完成）

| # | 前置项 | 处置 |
|---|---|---|
| 1 | `chenfeng27/feeds.toml` sm8635 commit → `1de4265` | ✅（`00f7a0e`，即 §185 H2）|
| 2 | `sm8635-common/patches/xnu-12377/series` 缺失的补丁文件 | ✅（`962df21`，即 §185 H4）|
| 3 | `test_boot_template.py` 全局 monkey-patch 收窄 | ✅ 改为 `setUpModule`/`tearDownModule` 作用域（fork `fdad1c3`）|

附带修复 §185 的 M6：`boot_template.py` 的 `FORMAT_AUTO` 回退分支保留 `memlimit=MAX_FV*2`，畸形输入不会 OOM。

fork `test_boot_template.py` 本地 13 项测试通过（`setUpModule` 收窄后行为不变）。

### 目标构建

run **`49155233248`**（`steps=kernel`、`xcode=26.6`）进行中。预期 prelink 阶段停在
`prelink regression policy names another kernelcache`（板级策略仍绑 iPad 摘要 `38e6d9fa…`），
但 `prelink-logged.py` 会把 iPhone 24A446 真实内核的全部 missing/stubbed 站点一次性打印到日志。

### 下一步（第一阶段收口）

1. 构建结束后下载 artifact 的 `prelink.log`；
2. `python3 ios27/derive_prelink_policy.py <prelink.log> --write` 生成绑定 `fa07057b…` 的 iPhone 策略；
3. 人工复核差异后提交 `package/prelink-regression.json`；
4. 再跑一次 CI 转绿，并用 `check_ci_identity.py <新日志>` 验收返回码 0。

### 当前各仓库 HEAD

| 仓库 | HEAD |
|---|---|
| AodingGHS/UniXNU | `fdad1c3`（M5/M6）|
| AodingGHS/UniXNU-sm8635-common | `d7b53b9` |
| AodingGHS/UniXNU-chenfeng27 | `bf97f60` |
| AodingGHS/chenfeng27-workspace | `bcc7b3b` |
'''
if '## 186.' not in s:
    p.write_text(s.rstrip('\n') + '\n' + add, encoding='utf-8')
    print('STATUS section 186 appended')
else:
    print('STATUS 186 already present')
PY
grep -c '^## 186' "$W/STATUS.md"
echo "STATUS_186_DONE"
