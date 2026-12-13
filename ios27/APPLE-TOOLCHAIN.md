# 获取 Apple 工具链（方案 A）

目标：得到含 **Apple clang** 的工具链，使 XNU 12377 的 arm64e 源码（四参数 `__ptrauth`）可编译。
Apple clang 只随 Xcode 发布；Linux 上的发行版 clang（含 Swift 6.1.2 的 clang 17）实测均不支持该语法，
见 [TOOLCHAIN-RESEARCH.md](TOOLCHAIN-RESEARCH.md)。

到货后先跑验证脚本：`bash ios27/check-apple-toolchain.sh <TOOLCHAIN> [SDK]`（无参数时打印用法）。

## 途径 1：sheng 实验室导出（文档给出的正规路线）

`docs/guide/build-kernel.md`：sheng 的 macOS 实验室用 `export_build_inputs=true` 导出
缓存的 XNU 对象、内核头文件、iPhoneOS SDK 与 **Xcode 26.6 编译器工具**，产物里含
`compiler-toolchain.tar.zst`；解压得到 `TOOLCHAIN`（`bin/` + `lib/`）。

```sh
# 解压
tar --zstd -xf compiler-toolchain.tar.zst          # 得到 TOOLCHAIN/
# 就地验证（本仓库新增）
bash ios27/check-apple-toolchain.sh "$PWD/TOOLCHAIN" /path/to/SDK
```

随后按文档：

```sh
python3 scripts/relocate-xnu-cache.py TREE --metadata build-paths.json \
  --sdk SDK --device DEVICE --toolchain TOOLCHAIN
./unixnu build kernel -D DEVICE --os macos-27 --data-ramdisk SEED \
  --kernel-sdk SDK --kernel-tools TOOLCHAIN/bin
```

**前提**：实验室访问权限（`docs/porting/macos.md` 提到仓库 secrets `UNIXNU_UNIQUE_CHIP_ID`、
`UNIXNU_LAB_PASSWORD`）。这一条我无法自行完成，需要你或维护者触发导出。

## 途径 2：本机 Mac + Xcode 26.6

任何装了 Xcode 26.6 的 Mac 都能提供同款编译器：

```sh
# 验证
xcrun --find clang
xcrun clang++ --version          # Apple clang 版本行
# 取出来给 Linux 用（bin + lib 及其依赖）
rsync -a --relative "$(xcrun --find clang)" "$(xcrun --find ld)" \
  /Applications/Xcode_26.6.app/Contents/Developer/Toolchains/XcodeDefault.xctoolchain/usr/lib \
  ~/export/TOOLCHAIN/
```

产物目录含 `bin/` 与 `lib/`，拷回本机后用 `check-apple-toolchain.sh` 验证。
注意：Apple clang 是 macOS 可执行文件，**不能在 Linux 上直接运行**。若要在本机 Linux 用，
需要 macOS 上完成编译，或把本机构建放到 macOS/CI 上跑。

## 途径 3：GitHub `macOS build` 工作流（本机无 Mac 时的官方方式）

`.github/workflows/macos.yml`（文档 `docs/building.md` §macOS runner）：

- 跑在 `macos-26` runner 上，输入 `xcode` 默认 **26.6**，正好匹配；
- fork 仓库并启用 Actions，选择 device repository / ref / defconfig / steps；
- **只上传脱敏文本日志，不上传镜像或工具链**。

也就是说：这条路线能**在 CI 上完成 arm64e 内核编译**，但拿不回工具链本体。要让它构建本项目，
还需要一个真实的 chenfeng/ios27 设备仓库（当前 `ios27/config-check/socs/sm8635/soc.toml` 只有 69 字节标识）。

## 各途径能带来什么

| 途径 | 得到 Apple clang | 能在本机 Linux 编 arm64e | 需要什么 |
|---|---|---|---|
| 1. sheng 实验室导出 | ✅ `TOOLCHAIN` | ⚠️ 取决于导出物是否含 Linux 可执行工具；文档用法是**在 macOS 上**跑 | 实验室权限 |
| 2. 本机 Mac | ✅ | ❌（Apple clang 不能在 Linux 运行）| 一台装了 Xcode 26.6 的 Mac |
| 3. GitHub macOS runner | ❌（只出日志）| ✅ 在 CI 上 | fork + Actions；真实设备仓库 |

## 结论

- 若你有**实验室权限**：走途径 1，把 `compiler-toolchain.tar.zst`（或 `TOOLCHAIN`）给我，我立刻验证并继续。
- 若你有**Mac**：走途径 2，在 Mac 上直接跑 `./unixnu build kernel`，把日志给我；或导出 `TOOLCHAIN` 供归档。
- 若两者都没有：走途径 3，但需要先把 chenfeng/ios27 做成真实设备仓库（补齐 SM8635 平台源），
  才能在 CI 上得到"编译到哪一步"的日志。

在拿到其中任一项之前，本机只能做方案 D（三参数隔离副本）来提前暴露后续错误。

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
