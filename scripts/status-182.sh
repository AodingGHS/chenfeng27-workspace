#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/status-182.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
python3 - <<'PY'
import pathlib
p = pathlib.Path('/mnt/e/新建文件夹 (2)/STATUS.md')
s = p.read_text(encoding='utf-8')
add = '''
## 182. 策略推导工具与测试；确认板级策略绑定 iPad 缓存（2026-12-14 03:10）

按交接第 8 节第 2 项的离线准备，新增策略推导/比对工具，并把"板级策略绑定另一份缓存"这一阻塞
变成**可自动检测**的状态。未操作手机、未推送、未触发远程构建。

### 新增文件

| 文件 | 作用 |
|---|---|
| `ios27/derive_prelink_policy.py` | 从 `prelink-logged.py` 导出的记录解析 missing/stubbed 站点与分支，推导"按实测计数"的策略，并与现有 `package/prelink-regression.json` 比对。默认只报告；`--write` 才重写文件 |
| `ios27/test_derive_prelink_policy.py` | 9 项单元测试：解析（含坏计数/无记录拒绝）、推导（保留实测计数与仍存在的要求分支）、差异检测（pin 不符、多站点、策略允许但记录缺失）、`--write` 往返 |

### 关键发现（工具对真实记录的首跑）

对 `build-logs/ci-macos/artifacts/unixnu-chenfeng27-logs-1/prelink.log`（目标仓库 iPadOS 参考构建）：

```
record: 1152 sites, 0 branches, 17 missing owners, 28 stubbed owners
policy is stale: 1 differences
  kernelcache_sha256 differs from the profile pin
exit=1
```

板级策略的 `kernelcache_sha256` 仍是 iPad 缓存 `38e6d9fa…`，而 iPhone profile 的 pin 是
`fa07057b…`。也就是说，**现在若真跑一次 iPhone 目标的 prelink，`kernel.py` 会以
"policy names another kernelcache" 拒绝**。这与交接第 4 节"板级策略绑定另一份缓存"一致。

按第 4 节要求，**策略文件保持原状未改**；推导工具让该差异持续可见，并且只有拿到目标内核的
prelink 记录、经人工复核后才能 `--write` 重生成（重生成会同时写入目标 pin 与实测站点）。

合成测试同样通过：额外站点（exit 1，列出地址）、策略允许但记录缺失（exit 1）、
正确记录（与 pin 一致时 exit 0）。

### 测试数量变化说明

`unittest discover -s ios27` 由交接基线的 **25 项增至 34 项**，全部通过（新增的 9 项来自
`test_derive_prelink_policy.py`；已检查测试发现目录，无意外纳入）。

### 复现本轮全部检查（沿用第 5 节）

| 检查 | 结果 |
|---|---|
| `unittest discover -s ios27` | **34 项 OK** |
| `check_selection.py` | exit 0，`workflow_default_is_target: true`，三项拒绝通过 |
| `check_ci_identity.py` | exit 1（历史 iPad 日志，符合预期）|
| `check_adt_memory.py` | exit 0，81 项补丁计划，`strict_profile_passed=false`、`boot_ready=false` |
| `check_iphone.py` | exit 1（`kernel identity or prelink settings changed`，§181 已说明原因）|
| `derive_prelink_policy.py`（真实记录）| exit 1（pin 不符，预期）|

### 当前未提交改动（保留，勿覆盖）

- 板仓库：`README.md`、`profiles/os/ios-27.0.1-24A446/profile.toml`（协作者）+
  `board.toml` 的 `os_profile` 改为 iPhone（本会话）；
- fork `~/UniXNU-fork`：未跟踪目录 `profiles/os/ios-27.0.1-24A446/`（本会话安装，本地有效）；
- `ios27/check_selection.py`、`ios27/derive_prelink_policy.py`、`ios27/test_derive_prelink_policy.py`
  为本会话新增（未纳入任何 git 提交）。

### 剩余阻塞（不变，下一轮仍按 §8 顺序）

1. 没有 iPhone 目标的实际构建产物与 prelink 记录 → 策略无法正式重推导；
2. 加载器/内核版本差异（Darwin 27.0.0 / XNU 13432 vs 暂用 12377）；
3. ADT 内存节点仍缺（`ADT handoff requires one contiguous DRAM range`）；
4. `check_iphone.py` 严格断言与板级 prelink 字段的取舍未定。
'''
if '## 182.' not in s:
    p.write_text(s.rstrip('\n') + '\n' + add, encoding='utf-8')
    print('STATUS section 182 appended')
else:
    print('STATUS 182 already present')
PY
grep -c '^## 182' "$W/STATUS.md"
echo "STATUS_182_DONE"
