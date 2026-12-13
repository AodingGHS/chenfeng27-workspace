#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/device-repo-report.log"
OUTDIR="$W/build-logs/ios27-20261213"
mkdir -p "$(dirname "$LOG")" "$OUTDIR"
exec >"$LOG" 2>&1
OUT="$HOME/UniXNU/out/chenfeng27/ipados-27.0.1-24A446/chenfeng27"

echo "=== collect evidence ==="
cp -f "$OUT/logs/kernel-bootstrap.log" "$OUTDIR/probe-kernel-bootstrap.log" 2>/dev/null
cp -f "$OUT/xnu-patches.list" "$OUTDIR/probe-xnu-patches.list" 2>/dev/null
cp -f "$OUT/xnu-inputs.json" "$OUTDIR/probe-xnu-inputs.json" 2>/dev/null
cp -f "$W/build-logs/device-repo-defconfig.log" "$OUTDIR/" 2>/dev/null
cp -f "$W/build-logs/device-repo-probe-fetch.log" "$OUTDIR/" 2>/dev/null
cp -f "$W/build-logs/device-repo-probe-build.log" "$OUTDIR/" 2>/dev/null
ls -l "$OUTDIR" | head

echo
echo "=== exact first error ==="
grep -n -m 3 "must take between 1 and 3 arguments" "$OUTDIR/probe-kernel-bootstrap.log"
echo
echo "=== which translation unit ==="
grep -n -m 3 "firehose_buffer.c" "$OUTDIR/probe-kernel-bootstrap.log" | head -3
echo
echo "=== patch count applied ==="
wc -l < "$OUTDIR/probe-xnu-patches.list"
echo "=== inputs ==="
head -20 "$OUTDIR/probe-xnu-inputs.json" 2>/dev/null

python3 - <<'PY'
import pathlib
w = pathlib.Path('/mnt/e/新建文件夹 (2)')
doc = '''# 设备仓库骨架与首个真实编译错误（2026-12-13 10:20）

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
'''
pathlib.Path('/mnt/e/新建文件夹 (2)/ios27/DEVICE-REPO-SKELETON.md').write_text(doc, encoding='utf-8')
print('doc lines:', len(doc.splitlines()))
PY
echo "DEVICE_REPO_REPORT_DONE"
