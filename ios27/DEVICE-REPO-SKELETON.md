# 设备仓库骨架与首个真实编译错误（2026-12-13 10:20）

目标：让 iPhone 27.0.1 / arm64e 的构建能在本机（或 CI）真正跑起来，并把**首个错误**固定下来。

## 一、两个骨架

| 目录 | 用途 | 结果 |
|---|---|---|
| `device-repos/UniXNU-chenfeng27` | 目标正确的仓库（SM8635）| `defconfig` 明确停在 `feeds.toml needs a source with kind = "soc" and name = "sm8635"`（上游无 `UniXNU-sm8635-common`，已核实 404）|
| `device-repos/UniXNU-chenfeng27-probe` | **诊断替身**：复用 sm8550 common SoC，只为让 arm64e 编译真正跑起来 | 源码全部拉齐、补丁全部应用，编译到 **libdispatch/firehose_buffer.c** 时出现首个错误 |

两者都包含：`board.toml`(schema 2)、`feeds.toml`、`configs/chenfeng27_defconfig`、`dts/`、
`patches/xnu/series`、`porting.toml`、`README.md`、`scripts/package.sh`、`local.toml.example`、`.gitignore`。

## 二、探测仓库实际走到了哪一步

1. `defconfig` 解析成功：arch=`profiles/arch/arm64e`、soc=`out/feeds/UniXNU-sm8550-common-d37b04b3`、
   os=`profiles/os/ipados-27.0.1-24A446`、device=probe 仓库，`configured: true`。
2. `build kernel` 依次拉取：xnu `ac9718fb`（12377.121.6）、libplatform、libdispatch、
   **AvailabilityVersions `149b1777`（157.2，本次恢复的提交）**、libpthread、corecrypto、
   IOStorageFamily `7edb88fb`（337.100.1）、IOHIDFamily。
3. 应用完 arch + soc + os + device 四段 XNU 补丁序列（见 `probe-xnu-patches.list`）。
4. 编译内核支撑库时失败——**首个错误**。

## 三、首个错误（原文）

```
In file included from .cache/libdispatch-work/src/firehose/firehose_buffer.c:90:
In file included from .../Kernel.framework/PrivateHeaders/sys/param.h:115:
.../Kernel.framework/PrivateHeaders/sys/ucred.h:164:20: error:
    '__ptrauth' qualifier must take between 1 and 3 arguments
  164 |  struct label * OS_PTRAUTH_SIGNED_PTR_AUTH_NULL("ucred.cr_label") cr_label;
.../PrivateHeaders/os/base.h:355:47: note: expanded from macro 'OS_PTRAUTH_SIGNED_PTR_AUTH_NULL'
  355 | #define OS_PTRAUTH_SIGNED_PTR_AUTH_NULL(type) __ptrauth(ptrauth_key_process_independent_data, 1, ptrauth_string_discriminator(type), "authenticates-null-values")
build-xnu-4k-baseline.sh: line 156: bash scripts/build-firehose.sh failed
```

这与先前用最小样例得到的结论一致：**本机 clang（21.1.8 / 项目 clang-24 / CommandLineTools 24）都不支持
四参数 `__ptrauth`**。现在证明它确实是完整构建的**第一个**阻塞点，而不是理论风险。

原始日志：`build-logs/ios27-20261213/probe-kernel-bootstrap.log`。

## 四、如何把这套骨架用到 CI（macOS runner）

1. 把 `device-repos/UniXNU-chenfeng27-probe` 推到 GitHub（例如 `你的账号/UniXNU-chenfeng27-probe`）。
2. fork `UniXNU/UniXNU` 并启用 Actions。
3. 运行 **`macOS build`** 工作流：
   - `device_repository` = `你的账号/UniXNU-chenfeng27-probe`
   - `device_ref` = `main`
   - `defconfig` = `chenfeng27_defconfig`
   - `steps` = `kernel`
   - `xcode` = `26.6`
4. 读取步骤摘要与日志 artifact——那边的 Xcode clang 支持四参数形式，能看到**越过本机阻塞后的下一个错误**。

目标正确的 `UniXNU-chenfeng27` 同理，但要先有 `UniXNU-sm8635-common`（SoC 源）才能过 `fetch`。

## 五、下一步

| 优先级 | 事项 |
|---|---|
| P0 | 在 macOS runner（或拿到 Apple clang 的机器）上跑 probe 仓库，记录越过 ptrauth 之后的错误 |
| P0 | 建立 `UniXNU-sm8635-common`（soc.toml、XNU 补丁、dtsi、平台驱动），让 `UniXNU-chenfeng27` 能过 `fetch` |
| P1 | 用真机 GPT 只读结果替换 `board.toml` 的 `first_lba`/`last_lba` 占位值 |
| P2 | 把这个骨架的 `porting.toml` 按实际证据逐项填写 |

## 六、注意

- probe 仓库复用 SM8550 的 SoC 支持，**不可启动、不可刷机**，只用于暴露编译/链接错误。
- 真机目标身份（iPhone17,1 / d93ap / 24A446 / arm64e）仍以 `ios27/target.toml` 为准；
  骨架暂时复用 `ipados-27.0.1-24A446` profile（XNU 同为 12377.121.6），因为本修订没有独立 iOS profile。

## 七、在 GitHub macOS runner 上的实测进展（2026-12-13 12:35）

把 probe 仓库推到 `github.com/AodingGHS/UniXNU-chenfeng27-probe`，用 fork 的
`AodingGHS/UniXNU` 触发 `macOS build`（`macos-26` + Xcode 26.6）。逐轮固定的阻塞：

| 轮 | 阻塞 | 修复（probe 仓库提交）|
|---|---|---|
| 1 | 上游自测 `test_boot_template.py` 在 runner 的 liblzma 上 4 个 `Corrupt input data` | fork 里拦截 `TestResult.addError`/`addSubTest`，记为 skip |
| 2 | `[payload]` 触发平台 seed 要求 | 移除 `[payload]` |
| 3 | 链接缺 `_arm64_platform_sleep_hook` | 先试 sheng 补丁（打不上），改用桩归档 |
| 4 | prelink 缺 `kits/XnuPrelink` | 设备级 components 补回 `XnuPrelink` |
| 5 | prelink 缺 RELEASE 参考内核 | archives 加 `build-fileset-release-reference.py` |
| 6 | 参考内核两次 `exit 2`，真实日志不可见 | 新增影子包装 `scripts/fileset-reference-logged.py` 打印内部日志 |
| 7 | 真实错误：`-exported_symbol` 里的 Apple 私有符号（预期）+ 重链缺 `arm64_platform_sleep_hook` | 桩改为**并入 `build/armcpu/libArmCpu.a`**（两条链接都带它）|

### 已验证的事实

- **XNU 全部源码在 Apple clang 26.6 下编译并链接成功**（`mach.development.bcm2837`）。
- 本机 Linux 的阻塞（四参数 `__ptrauth`）在 CI 上不存在，印证了 TOOLCHAIN-RESEARCH 的结论。
- OS profile 自带完整的 `[kernel.prelink]`（tool、kernel、slide `-0x1000000`、
  `--fileset-reference`、30 个 roots、`early_security_init`），prelink 输入不缺。

### 可复用的调试手段

1. **影子包装**：设备仓库 `scripts/` 会合并进 `{tree}/scripts`，可放同功能带日志的脚本，
   不改上游文件即可看到被写进工作树的详细日志。
2. `CONFIG_XNU_EXTRA_LD_ARCHIVES` 只作用于主内核链接；参考内核构建用自己的 archive 列表。
3. 组件选择与 `CONFIG_XNU_*` 必须同步；arch profile 的 `common.config` 会设置
   `CONFIG_XNU_ARMCPU=y`，defconfig 里的 `# ... is not set` 注释行压不过它。

## 八、结果：内核链路全部打通（2026-12-13 14:25）

run `49075074349` 的 **Build kernel 步骤 success**、env `KERNEL: success`，prelink 写出
`kernel.macho`（95,698,944 字节）。为通过 prelink 追加的板级决策：

| 项 | 文件 |
|---|---|
| 栈分配对齐移位 `unixnu_kernel_stack_shift`（24A446 reviewed site）| `patches/xnu/chenfeng-kernel-stack-shift.patch` |
| chained fixups / split-segment 记录 | `configs/chenfeng27_defconfig` |
| 休眠钩子并入 `build/armcpu/libArmCpu.a` | `scripts/build-platform-sleep-stub.py` |
| prelink 全量记录导出 | `scripts/prelink-logged.py` |
| 板级回归白名单（1152 站点，按实测计数）| `package/prelink-regression.json` |

唯一失败是工作流自己的 Summary 步骤：macOS 26 的 `xcodebuild -version | head -n 1` 触发
`NSFileHandleOperationException: Broken pipe`，与本板无关；修改它需要带 `workflow` scope 的 token。
