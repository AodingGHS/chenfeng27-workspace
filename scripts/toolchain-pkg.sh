#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/toolchain-pkg.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
python3 - <<'PY'
import pathlib, re
p = pathlib.Path('/mnt/e/新建文件夹 (2)/ios27/APPLE-TOOLCHAIN.md')
t = p.read_text(encoding='utf-8')
add = '''
## 附：这个包到底叫什么、在哪

来自 `UniXNU/UniXNU-sheng` 仓库的 GitHub Actions 工作流
**`Export local kernel build inputs`**（`.github/workflows/export-kernel-cache.yml`，`runs-on: macos-26`，
启动时 `xcode-select -s /Applications/Xcode_26.6.app`）。

### 名字

| 层级 | 名称 |
|---|---|
| GitHub Actions **artifact** | **`local-kernel-build-inputs`** |
| 其中我们要的文件 | **`compiler-toolchain.tar.zst`** |
| 解压后 | 目录 **`toolchain/`**，内含 `bin/` 与 `lib/`（文档里记作 `TOOLCHAIN`）|
| 保留期 | **1 天**（`retention-days: 1`），过期要重新跑 |

### artifact 里还有

`kernel-cache.tar.zst`（缓存的 XNU 对象/头文件）、`iphoneos-sdk.tar.zst`、`toolchain-linker.tar.zst`
（`ld-classic`）、`toolchain-library-deps.tar.zst`、`build-paths.json`（记录 tree/sdk/toolchain 路径与
`clang --version`、`xcodebuild -version`）。

### `toolchain/bin` 的内容

`clang`、`clang++`、`ld`、`ld-classic`、`ar`、`ranlib`、`libtool`、`nm`、`strip`、`dsymutil`、`migcom`、
`iig`、`tightbeamc`、`ctfconvert`、`ctfmerge`；`lib/` 下有 `libclang.dylib`、`libLTO.dylib`、
`libIndexStore.dylib`、clang 资源目录，以及用 `otool -L` 递归补齐的非系统 dylib 依赖。

### 触发方式

1. 直接 `workflow_dispatch`，输入 `cache_key` = 一次成功 macOS 构建的 kernel cache key；
2. 或作为 `workflow_call`（`sheng` 的 `macos-lab.yml` 在 `export_build_inputs=true` 时调用它）。

### ⚠️ 重要更正：这些是 macOS 可执行文件

工作流全程用 `otool -L`、`xcrun`、`xcodebuild`，导出的 `clang`/`ld` 是 **Mach-O（Darwin）程序**。
也就是说：

- 该 tarball 的用途是让**没有 Xcode 26.6 的 Mac** 使用实验室同款编译器；
- **它不能在 Linux（本机 WSL）上直接运行**，所以"拿到 tarball 就在本机编 arm64e"这条路并不成立
  （此前我把它列为"推荐"，是遗漏了这一点）。

要在本机之外推进，只有三种真实可行的执行环境：

| 执行环境 | 做法 | 需要的资源 |
|---|---|---|
| macOS 机器（装了 Xcode 26.6 或该 TOOLCHAIN）| `relocate-xnu-cache.py` + `./unixnu build kernel --kernel-tools TOOLCHAIN/bin` | 一台 Mac |
| GitHub `macOS build` 工作流（`macos-26` + Xcode 26.6）| 见 `docs/building.md` §macOS runner | fork + Actions |
| 本机 Linux + Darling 之类 Darwin 兼容层 | 运行 Apple clang | 实验性、不推荐 |
'''
if '这个包到底叫什么' not in t:
    p.write_text(t.rstrip('\n') + '\n' + add, encoding='utf-8')
    print('APPLE-TOOLCHAIN.md: artifact naming section added')
else:
    print('already present')
PY
grep -c 'local-kernel-build-inputs' "$W/ios27/APPLE-TOOLCHAIN.md"
echo "TOOLCHAIN_PKG_DONE"
