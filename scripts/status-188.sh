#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/status-188.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
python3 - <<'PY'
import pathlib
p = pathlib.Path('/mnt/e/新建文件夹 (2)/STATUS.md')
s = p.read_text(encoding='utf-8')
add = '''
## 188. 第一阶段达成：首个 iPhone 24A446 内核全链路构建 + 身份验收返回 0（2026-12-14 04:25）

### 里程碑

run **`49157435872`**（`steps=kernel`、`xcode=26.6`、`device_repository=AodingGHS/UniXNU-chenfeng27`）
**success**，无失败步骤。这是首个用**真实 SM8635 硬件描述 + iPhone 27.0.1 身份**跑通的 arm64e 内核构建。

| 项 | 值 |
|---|---|
| prelink 产物 | `kernel.macho` **93,634,560 字节**，sha256 `c0fd6f82b4e89e6ffd34ad3e5a49ec7512debe545ef01abbe5fd59985c4b8ba2` |
| 固件 | `iPhone17,1_27.0.1_24A446_Restore.ipsw` |
| 输出目录 | `out/chenfeng27/ios-27.0.1-24A446/chenfeng27` |
| 预链接站点 | 1537（162 missing + 1375 stubbed）|
| 回归策略 | `package/prelink-regression.json` 已重生成，绑定 `fa07057b…` |

### 身份验收（`check_ci_identity.py <新日志>`）

**返回 0**，关键字段：

```
default_matches: true        policy_matches: true
logged_ipsw_files: ["iPhone17,1_27.0.1_24A446_Restore.ipsw"]
logged_kernels: [["ios-27.0.1-24A446", "c0fd6f82…"]]
checks: {ipsw:true, profile:true, sm8635:true, native_path:true, build_inputs:true}
log_matches_target: true
```

`prelink_verified` 恒为 false——脚本按其文档只证身份不证可启动。

### 为此修的检查脚本

`ios27/check_ci_identity.py` 的严格断言原本要求 profile 的 `[kernel.prelink]` 只含
`kernel`+`kernelcache_sha256` 两项；本轮 profile 合法新增了 `roots`/`extra_args`（fileset 配对机制），
断言已改为「身份项必须匹配、额外键仅允许 `roots`/`extra_args`」（workspace `5609fd2`）。

### 产物留存状态（重要）

CI 工作流只上传**脱敏文本日志**，并在收尾步骤删除专有输入。因此 `kernel.macho` 的二进制**未留存**，
只有其 sha256 与 prelink 记录。进入第二阶段（`check_loader_header.py` 核对真实产物布局）前，需要：
- 改工作流上传产物（需合规评估），或
- 在自建 macOS 环境复现并留存该文件。

### 第一阶段结论

目标构建链路（本地 + CI）已完全一致：feeds 锁 1de4265、xnu-12377 补丁齐全、fork 测试收窄、
iPhone profile 含 roots/fileset 参数、prelink 策略绑定 fa07057b 且按实测站点。第一阶段「锁定
iPhone 目标构建」完成。
'''
if '## 188.' not in s:
    p.write_text(s.rstrip('\n') + '\n' + add, encoding='utf-8')
    print('STATUS section 188 appended')
else:
    print('STATUS 188 already present')
PY
grep -c '^## 188' "$W/STATUS.md"
echo "STATUS_188_DONE"
