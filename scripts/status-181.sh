#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/status-181.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
python3 - <<'PY'
import pathlib
p = pathlib.Path('/mnt/e/新建文件夹 (2)/STATUS.md')
s = p.read_text(encoding='utf-8')
add = '''
## 181. 按交接第 8 节第 1 项：离线配置选择测试（2026-12-14 02:50）

按 [AI-HANDOFF.md](AI-HANDOFF.md) 第 11 节的指令，未操作手机、未推送、未触发远程构建。本轮完成
第 8 节第 1 项：**验证实际工作流能否选择 iPhone17,1 / d93ap / 24A446**，并保留 iPad 对照与策略摘要检查。

### 新增：`ios27/check_selection.py`

该脚本用与 macOS 工作流相同的解析路径（同一板仓库、defconfig、目录布局），在临时 CLI 树中分别解析
**默认组**与**参考组**，并保留可复核报告 `build-logs/sm8635/ios-27.0.1-24A446/selection.json`。

| 组 | 解析结果 |
|---|---|
| 默认组（不传 `--os`，即工作流路径）| `ios-27.0.1-24A446`，iPhone17,1 / d93ap / 24A446，输出目录含 `ios-27.0.1-24A446`，策略 pin `fa07057b…` |
| 参考组（`--os ipados-27.0.1-24A446`）| `ipados-27.0.1-24A446`，iPad17,3 / j820ap / 24A446，策略 pin `38e6d9fa…` |

脚本还验证三项拒绝，均按预期失败：

```
same-version wrong firmware: rejected   ← 同版本同 build、但 product 改成 iPad17,3
missing OS profile:          rejected   ← --os ios-27.0.1-000000
mismatched prelink policy:   rejected   ← profile 的 kernelcache_sha256 改成全 0
```

同轮断言：`profiles.soc` 指向本板 SM8635 源、本地 SoC 检出 HEAD 与 `feeds.toml` pin
（`e1bedbd…`）一致、`prelink.kernel` 为目标路径、`regression_policy` 为板级副本。

### 为让"默认路径"可选，做了两处本地改动（未提交、未推送）

1. `~/UniXNU-fork/profiles/os/ios-27.0.1-24A446/`：把板仓库的 iPhone profile 安装到本地 fork
   （`git status` 显示为未跟踪目录）。这是 §7.1 指出的缺口：fork 的 profiles/os 原本没有这份配置。
2. `device-repos/UniXNU-chenfeng27/board.toml`：`os_profile` 由 `ipados-27.0.1-24A446` 改为
   `ios-27.0.1-24A446`（工作树改动，未提交）。

**注意**：这两处属于本地工作成果，换了机器或重新克隆不会带走；在推送或发起 CI 之前应先复核。
协作者的未提交改动（`README.md`、`profiles/os/ios-27.0.1-24A446/profile.toml`）保持原样。

### 复现与结果（第 5 节检查）

| 检查 | 结果 |
|---|---|
| `python3 ios27/check_selection.py` | **exit 0**，`workflow_default_is_target: true`，三项拒绝通过 |
| `python3 -m unittest discover -s ios27 -p 'test_*.py'` | **25 项通过**（与交接基线一致）|
| `python3 ios27/check_ci_identity.py` | **exit 1**，`log_matches_target: false`、`prelink_verified: false`——历史 iPad 日志，符合预期 |
| `python3 ios27/check_adt_memory.py` | **exit 0**，profile `ios-27.0.1-24A446`、ipsw iPhone17,1、补丁计划 **81 项**；`strict_profile_passed=false`、`boot_ready=false` |
| `python3 ios27/check_iphone.py` | **exit 1**，`ValueError: kernel identity or prelink settings changed` |

最后一项与 §5 的"严格校验仍受板级预链接配置阻塞"一致，但**具体原因已变**：该脚本要求
`board.kernel.prelink` 严格等于 `{kernel, kernelcache_sha256}` 两项，而板级策略现在多出
`tool`、`regression_policy`。这不是目标配置选错，而是严格身份校验尚未适配板级预链接字段；
在决定是否放宽该断言前，应保留此失败为可见状态。

### 本轮未做的事（遵循交接）

- 未触发 CI、未推送任何仓库、未重启或刷写手机、未重复 MR3；
- 未修改历史策略文件（`package/prelink-regression.json` 的 1152 站点与置空的
  `required_original_branches` 保持原状）；
- 未把 `check_iphone.py` 的严格断言改成宽松通过。

### 剩余阻塞（下一轮建议顺序）

1. **真实目标内核尚未产出**：默认配置已能选到 iPhone 身份，但还没有一次 iPhone 目标的
   macOS 构建产物；需要授权后再触发，并保存实际 `kernel.macho` 及其 SHA-256。
2. **目标预链接策略未验证**：现有白名单源自替身内核，`required_original_branches` 为空；
   必须用目标内核的 prelink 记录重新推导。
3. **加载器版本差异**：原厂 24A446 为 Darwin 27.0.0 / XNU 13432.2.10，暂用源码 12377.121.6（§7.2）。
4. **ADT 内存节点**：板级 DTS 仍无启用的根级 memory 节点，`ADT handoff requires one contiguous
   DRAM range`（§7.3）。
5. **`check_iphone.py` 严格断言**与板级 prelink 字段的差异需要明确取舍（放宽或改造）。
'''
if '## 181.' not in s:
    p.write_text(s.rstrip('\n') + '\n' + add, encoding='utf-8')
    print('STATUS section 181 appended')
else:
    print('STATUS 181 already present')
PY
grep -c '^## 181' "$W/STATUS.md"
echo "STATUS_181_DONE"
