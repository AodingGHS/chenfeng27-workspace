#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/toolchain-research.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
cat > "$W/ios27/TOOLCHAIN-RESEARCH.md" <<'EOS'
# 完整 arm64e 内核编译：其他项目怎么做（2026-12-13 调查）

问题：XNU 12377 的 `OS_PTRAUTH_SIGNED_PTR_AUTH_NULL` 使用四参数
`__ptrauth(..., "authenticates-null-values")`，本机三个 clang（21.1.8、项目 clang-24、
CommandLineTools clang-24）都只接受 1–3 个参数。下面是对外调查与本机验证的结果。

## 1. 上游 LLVM：不支持，且相关 PR 未合入

| PR | 内容 | 状态 |
|---|---|---|
| [llvm/llvm-project#172187](https://github.com/llvm/llvm-project/pull/172187) | 给 `__ptrauth` 增加 options 参数（含 `authenticates-null-values`）| **closed，未合并**（created 2025-12-14，同分钟被关；`merged: false`）|
| [swiftlang/llvm-project#8946](https://github.com/swiftlang/llvm-project/pull/8946) | "Bring arm64e/ptrauth support to parity with main upstreaming branch" | **open，未合并**（2024-07 起）|

#172187 的作者说明：只做参数解析，明确写着 `authenticates-null-values` **"parsing but not yet the
implementation"**。也就是说，即使打了这个补丁，也只是能编过，不产生真正的空值认证语义。

## 2. Swift 官方 Linux 工具链：实测仍不支持

Swift 的 clang 来自 swiftlang/llvm-project（Apple fork）。但 #8946 未合并，因此发行版里没有该语法。

本机实测（下载官方 6.1.2 Ubuntu 24.04 工具链）：

```
clang version 17.0.0 (swiftlang/llvm-project bb511dfa7c889bf054eff34192ffc1f97278dd7f)
compiler_feature.cpp:2:12: error: __ptrauth qualifier must take between 1 and 3 arguments
```

与系统 clang 21、项目 clang-24 完全相同的错误。结论：**任何 Linux 上的公开发行版 clang 都没有四参数形式**。

## 3. 真正在 Linux 上做 arm64e 的项目：只编 kext/KC，不编 XNU

参考项目 **xhyper**（Gitee `gueeos-lite/xhyper`，文档
[`doc/macos/portable-el1/arm64e-kext-build.md`](https://gitee.com/gueeos-lite/xhyper/blob/mac/doc/macos/portable-el1/arm64e-kext-build.md)）的做法：

- 用 **官方 Swift 6.1.2 Ubuntu 24.04 发行包的 clang 17**（上游 commit `bb511dfa…`）编译 C++，
  实测能生成 **kernel ABI v0**（subtype `0xc0000002`）、虚表 key2 认证、key0/44384 地址辨识虚调用，
  重定位为 `ARM64_RELOC_AUTHENTICATED_POINTER`；
- 关键编译选项（其 238/240 轮补充）：
  `-fptrauth-function-pointer-type-discrimination`、
  `-fptrauth-vtable-pointer-address-discrimination`、
  `-fptrauth-vtable-pointer-type-discrimination`；
- 链接用 **cctools-port** 的 ld609（`--target=aarch64-apple-darwin20` 构建）；
- 用 `probe_arm64e_toolchain.py` 校验 IR、对象 subtype 与认证重定位，而不是只看 exit code；
- 他们**不编译 Apple XNU 源码**，因此不会碰到 `authenticates-null-values`。

同一文档还记录：Ubuntu clang 18/20 默认配置**不能**生成所需的 C++ 认证语义——说明"能编过"与
"ABI 正确"是两件事。

## 4. UniXNU 自己的 arm64e 路线：Apple 工具链

- `docs/guide/requirements.md` 明确把 **iOS 27.0.1 / iPhone17,1 / 24A446** 列为 arm64e 目标
  （正是本项目目标）。
- `docs/guide/build-kernel.md`：sheng 的 **macOS 实验室**导出 **Xcode 26.6 的编译器工具**，
  解压 `compiler-toolchain.tar.zst` 得到 `TOOLCHAIN`（`bin` + `lib`），再"本地构建"。
- `docs/porting/macos.md`：该工作流使用 **Xcode 26.6**、Python 3.14、LLVM/LLD 22。
- 本机 UniXNU 的 arm64e profile（`profiles/arch/arm64e`）只有 `profile.toml` + 配置片段 + XNU 补丁序列，
  **没有任何 ptrauth 语法相关的补丁**；其 Linux 工具链构建脚本只打
  `llvm-xnu-builtin-type.patch`（新增 `__builtin_xnu_type_summary`），不涉及四参数。

⇒ 结论：**arm64e 完整内核的正规路线是 Apple clang（Xcode 26.6），Linux 侧只负责 arm64**。

## 5. 对本项目的含义

| 方案 | 可行性 | 代价 |
|---|---|---|
| A. 取得 `compiler-toolchain.tar.zst`（Xcode 26.6 工具链）| **推荐**，与上游路线一致 | 需要从 sheng 实验室或维护者处获得该包；约几百 MB |
| B. 在 macOS 上构建 | 可行 | 需要 Mac 与 Xcode 26.6 |
| C. 打 #172187 补丁自己编 clang | 能编过，但**无语义**（作者自述未实现）| 编译 LLVM 数十分钟，产物仍不等价 Apple clang |
| D. 改两个头文件为三参数 | 能编过，**改 ABI**（11 个核心字段失去空值认证）| 仅可用于"记录下一个错误"，不可交付 |
| E. 用 Swift clang 17 + `-fptrauth-*` 编 kext | 已由 xhyper 验证 | 只适用于自写 kext/KC，不适用于 XNU 源码 |

## 6. 建议

1. 优先向项目/维护者索取 **`compiler-toolchain.tar.zst`**（Xcode 26.6 编译器 + SDK 工具），
   拿到后先跑 `ios27/compiler_feature.cpp`，再跑包含 `ucred.h`/`task.h`/`ipc_port.h` 的真实 TU。
2. 在此之前，用**方案 D 的隔离副本**继续把编译推进到下一个错误，并明确标注产物不可交付；
   这能提前暴露 SM8635 平台源、链接、预链接等后续问题。
3. 若将来要长期在 Linux 上自给自足，可跟踪 swiftlang#8946 与 llvm#172187 的进展（目前都未合入）。

## 参考

- [llvm/llvm-project PR #172187](https://github.com/llvm/llvm-project/pull/172187)
- [swiftlang/llvm-project PR #8946](https://github.com/swiftlang/llvm-project/pull/8946)
- [xhyper: 自有 arm64e 内核扩展的构建门](https://gitee.com/gueeos-lite/xhyper/blob/mac/doc/macos/portable-el1/arm64e-kext-build.md)
- [UniXNU: arm64e OS profiles](https://unixnu.com/porting/arm64e)
- [UniXNU: 构建内核（Xcode 26.6 工具导出）](https://unixnu.com/building) 与仓库内 `docs/guide/build-kernel.md`
- [clang Pointer Authentication 文档](https://clang.llvm.org/docs/PointerAuthentication.html)
EOS
echo "doc: $(wc -l < "$W/ios27/TOOLCHAIN-RESEARCH.md") lines"
echo "TOOLCHAIN_RESEARCH_DONE"
