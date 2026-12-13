#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/status-115.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
python3 - <<'PY'
import pathlib
w = pathlib.Path('/mnt/e/新建文件夹 (2)')
status = w / 'STATUS.md'
add = """
## 115. 按项目文档重定路线：回到「userdata 根镜像」主流程（2026-12-11 12:20）

### 115.1 与项目文档对照后发现的偏差

`docs/guide/boot.md` 与 `docs/guide/userdata.md` 规定的第一次根启动流程是：

1. `unixnu build userdata --ipsw <ipsw>` 生成 `userdata-root.img`（内含 OS / SystemOS 两个窗口 + manifest）；
2. `fastboot flash userdata out/.../userdata-root.img`；
3. `unixnu bootimg` 产出的 boot 镜像启动。

根策略由 **`scripts/unixnu/kernel.py` → `root_policies.prepare(ctx)`** 在 kernel 步骤绑定：
优先用本地 `build/verified-root-<window>`，否则用仓库自带 `scripts/policies/<os_profile>`。

**我们此前的偏差**：手写/移植 UFS 驱动（`build-native-ufs.sh` + 占位 key）去追 root 读取，
没有先做项目规定的 userdata 根镜像与策略绑定——所以即使 UTP 打通，也没有可验证的根。
这条路记为**暂存**（第 111 节已完整记录，随时可回）。

### 115.2 决定性差异：只有 27.0.1 有仓库策略

| OS 线 | 仓库策略 `scripts/policies/` | 结论 |
|---|---|---|
| ipados-17.7.11-21H461 | **无** | 本地生成策略需要 VerifiedRoot 主机校验产物（macOS 工具链），当前 Linux 环境无法生成 |
| ipados-27.0.1-24A446 | **有**（sheng 参考线）| 项目端到端支持的配置 |

⇒ 第一屏走 **27.0.1** 线（与 `UniXNU-sheng/board.toml` 的 `os_profile` 一致）。

### 115.3 已完成的准备

| 项 | 状态 |
|---|---|
| 21H461 IPSW | 已下载 6,835,124,840 字节，sha256 `c84ad24b…` 与 Apple 头一致 |
| 27.0.1 IPSW | 下载中（11,654,176,243 字节）|
| `board.toml [userdata]` | 已加几何（`first_lba=0, last_lba=59563139, lba_bytes=4096`，容量 243,970,621,440 = `fastboot getvar partition-size:userdata`）与 `windows`（OS / SystemOS）|
| `build userdata --os 17 --dry-run` | **通过**：OS 4918 MiB + SystemOS 3150 MiB |
| 17.7.11 userdata 镜像 | 后台生成中（仅存档用，缺策略）|

### 115.4 下一步（27 线）

1. 27.0.1 IPSW 下载完 → `unixnu build userdata -D chenfeng --os 27 --ipsw <27 ipsw>`；
2. `unixnu build kernel -D chenfeng --os 27`（触发 `root_policies.prepare`，绑定仓库策略）；
3. `unixnu bootimg` / `vendor_boot` 产出可刷镜像（payload 含 RootPolicies）；
4. `fastboot flash userdata` + `fastboot boot`。

⚠️ `flash userdata` 会覆盖设备原有 userdata（Android 数据全清），执行前需确认。
"""
text = status.read_text(encoding='utf-8')
if '## 115. 按项目文档重定路线' not in text:
    status.write_text(text.rstrip('\n') + '\n' + add, encoding='utf-8')
    print('appended section 115')
else:
    print('already present')
PY
echo "STATUS_115_DONE"
