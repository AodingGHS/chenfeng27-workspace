#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/status-166.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
GW=$(ip route | awk '/^default/ {print $3; exit}')
export HTTP_PROXY="http://$GW:7890" HTTPS_PROXY="http://$GW:7890"
export http_proxy="$HTTP_PROXY" https_proxy="$HTTPS_PROXY"
GH="$HOME/.local/bin/gh"
echo "=== run summary ==="
"$GH" run view 49105579917 -R AodingGHS/UniXNU \
  --json displayTitle,conclusion,url,createdAt \
  --jq '.url + "  " + .conclusion + "  " + .createdAt' 2>&1

python3 - <<'PY'
import pathlib
w = pathlib.Path('/mnt/e/新建文件夹 (2)')
status = w / 'STATUS.md'
s = status.read_text(encoding='utf-8')
add = '''
## 166. 全绿：arm64e 内核构建在 CI 上通过（2026-12-13 20:02）

run **`49105579917`**（`AodingGHS/UniXNU`，`macos-26` + Xcode 26.6）结论 **success**，全部步骤成功：

| 步骤 | 结果 |
|---|---|
| Check the inputs | ✅ |
| Install host tools / Report the runner toolchain | ✅ |
| **Build kernel**（编译 → 链接 → 板级归档 → 参考内核 → prelink → 回归校验）| ✅ |
| Collect the text logs / Upload the build logs | ✅ |
| **Summary** | ✅ |
| Remove proprietary inputs | ✅ |

### 本轮修的是工作流的 Summary 步骤

```
# 原来：macOS 26 的 xcodebuild 在 head 提前关闭管道时抛 NSFileHandleOperationException
xcodebuild -version | head -n 1

# 现在：不用管道
version="$(xcodebuild -version)"
echo "${version%%$'\\n'*}"
```

第一次改的时候插入行缩进写错（2 空格 vs 块内 10 空格），把 YAML 弄坏，GitHub 报
`could not find any workflows named macOS build`；修正后用 `yaml.safe_load` 校验通过再推。

### 权限

`gh auth refresh -h github.com -s workflow` 后 token scope 为
`gist, read:org, repo, workflow`，因此可以改 fork 的工作流文件。

### 复现入口（全绿这一轮）

| 项 | 值 |
|---|---|
| fork | `github.com/AodingGHS/UniXNU`（`fdac5e3`）|
| 设备仓库 | `github.com/AodingGHS/UniXNU-chenfeng27-probe`（`987629b`）|
| 参数 | `device_repository=AodingGHS/UniXNU-chenfeng27-probe`、`device_ref=main`、`defconfig=chenfeng27_defconfig`、`steps=kernel`、`xcode=26.6` |
| 日志 | `build-logs/ci-macos/run.log`、`build-logs/ci-macos/artifacts/` |

### 仍未改变的限制

- 回归白名单与 `required_original_branches` 是按**替身内核**（SM8550 SoC）标定的，发布前必须重新推导；
- 真实 SM8635 仍缺 `UniXNU-sm8635-common`（上游 404），目标仓库会在 `fetch` 阶段停止；
- 全程未操作手机。
'''
if '## 166.' not in s:
    status.write_text(s.rstrip('\n') + '\n' + add, encoding='utf-8')
    print('STATUS section 166 appended')
else:
    print('STATUS 166 already present')
PY
grep -c '^## 166' "$W/STATUS.md"
echo "STATUS_166_DONE"
