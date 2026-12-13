#!/usr/bin/env bash
# Generate two minimal device-repository skeletons for the iPhone 27.0.1 arm64e target.
#   UniXNU-chenfeng27        -- the honest target (needs a UniXNU-sm8635-common feed, which does not exist yet)
#   UniXNU-chenfeng27-probe  -- diagnostic: reuses the sm8550 common SoC so the arm64e kernel can actually compile
set -eu
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
OUT="$W/device-repos"
LOG="$W/build-logs/device-repo-skeleton.log"
mkdir -p "$(dirname "$LOG")"
mkdir -p "$OUT"
exec >"$LOG" 2>&1

make_repo() {
  local dir="$1" soc="$2" soc_source="$3" kit="$4" desc="$5" note="$6"
  mkdir -p "$OUT/$dir"/{configs,dts,patches/xnu,scripts,package,.github/workflows}

  cat > "$OUT/$dir/board.toml" <<TOML
"schema_version" = 2

["board"]
"name" = "chenfeng27"
"soc" = "$soc"
"description" = "$desc"
"kit" = "$kit"
"soc_source" = "$soc_source"
"os_profile" = "ios-27.0.1-24A446"

["userdata"]
# TODO: real GPT geometry. Read-only on the device before any write, never a guess.
"first_lba" = 0
"last_lba" = 0
"lba_bytes" = 4096

["kernel"]
"defconfig" = "chenfeng27_defconfig"
"archives" = [
  "component:ArmDTPlatform",
  "component:ArmCpu",
  "build-corecrypto-14.py",
  "build-corecrypto-14.py --namespace",
  "build-libpthread-kernel.py",
]
"config_fragments" = ["arch:configs/common.config", "os:configs/ios.config"]
"patch_series" = ["arch:patches/xnu/series", "os:patches/xnu/series", "device:patches/xnu/series"]

["firmware"]
# TODO: this board boots the existing Mu-chenfeng UEFI image; no DSC/fd is built for it yet.
"config" = "chenfeng"
"dsc" = "Platforms/Xiaomi/chenfengPkg/chenfeng.dsc"
"fd" = "Build/chenfengPkg/{target}_CLANGPDB/FV/SILICIUM_UEFI.fd"
"preflight" = []
"submodules" = ["Common/Mu"]
"patches" = []
"packages" = ["{uefi}", "{uefi}/Common/Mu", "{uefi}/Silicon/Qualcomm", "{uefi}/Silicon/Silicium"]

["payload"]
# TODO: root policies, data seed and boot runtime are not wired for this board yet.
"volume" = "CHENFENGESP"
"size_mib" = 96
"loader" = "firmware"
"title" = "Boot"
"dram_size" = "0x100000000"
"panic_screen" = true
"kernel_args" = ["-v", "serial=3", "debug=0x14e", "kt_fixed_zones=120", "cpus=1", "pmgr=2", "native-ufs-root=1"]
TOML

  cat > "$OUT/$dir/feeds.toml" <<FEEDS
# SoC and component sources. Only the pins listed here are fetched by \`unixnu fetch\`.
FEEDS

  if [ "$soc_source" = "sm8550" ]; then
    cat >> "$OUT/$dir/feeds.toml" <<FEEDS
[[source]]
kind = "soc"
name = "sm8550"
git = "https://github.com/UniXNU/UniXNU-sm8550-common.git"
commit = "2dc650ca76ae38715cd0712e60a44b14fe251745"
FEEDS
  else
    cat >> "$OUT/$dir/feeds.toml" <<FEEDS
# The SM8635 common SoC repository does not exist upstream (checked 2026-12-13:
# https://github.com/UniXNU/UniXNU-sm8635-common -> 404). \`unixnu fetch\` therefore
# cannot resolve \`soc = "SM8635"\`; this repository is the place to add the pin once
# the feed exists.
#
# [[source]]
# kind = "soc"
# name = "sm8635"
# git = "https://github.com/UniXNU/UniXNU-sm8635-common.git"
# commit = "<pin>"
FEEDS
  fi

  cat > "$OUT/$dir/configs/chenfeng27_defconfig" <<'DEFCONF'
# chenfeng (Xiaomi Civi 4 Pro, SM8635) on iOS 27.0.1 / arm64e.
# CONFIG_XNU_<NAME> becomes XNU_<NAME> for the kernel build.
CONFIG_XNU_BUILD_ARCHIVES=y
CONFIG_XNU_CRYPTO_BOOTSTRAP="source"
CONFIG_XNU_SOURCE_CORECRYPTO14=y
CONFIG_XNU_SOURCE_PTHREAD=y
CONFIG_XNU_ARM_DT_PLATFORM=y
CONFIG_XNU_ARMCPU=y
CONFIG_XNU_NATIVE_ARCH_TIMER=y
# No framebuffer, storage, GPU or network driver yet: the first goal is a kernel
# that compiles and links for arm64e.
# CONFIG_XNU_NATIVE_UFS is not set
# CONFIG_XNU_NATIVE_ADRENO is not set
DEFCONF

  cat > "$OUT/$dir/dts/chenfeng27.dts" <<DTS
// SPDX-License-Identifier: BSD-3-Clause
/dts-v1/;

// TODO: include the SM8635 SoC description once the SoC feed exists.
// /include/ "sm8635.dtsi"

/ {
    model = "Xiaomi Civi 4 Pro";
    compatible = "xiaomi,chenfeng", "qcom,sm8635";

    chosen {
        // Kept empty; the loader supplies the boot arguments.
    };
};
DTS

  cat > "$OUT/$dir/patches/xnu/series" <<'SERIES'
# Device-specific XNU patches, applied after the arch and OS series.
# Empty: this board needs no source change of its own yet.
SERIES

  cat > "$OUT/$dir/scripts/package.sh" <<'PKG'
#!/usr/bin/env bash
# Packaging entry point of this device repository (see docs/porting/packaging).
# The shared driver lives in the UniXNU checkout next to this repository.
set -euo pipefail
unixnu="${UNIXNU_DIR:-../UniXNU}/unixnu"
exec "$unixnu" package -D "$(cd "$(dirname "$0")/.." && pwd)" "$@"
PKG
  chmod +x "$OUT/$dir/scripts/package.sh"

  cat > "$OUT/$dir/porting.toml" <<PORTING
# Verification record. Every area starts unimplemented; fill in evidence, never intent.
schema_version = 2

[board]
name = "chenfeng27"
soc = "$soc"
state = "not started"

[kernel]
state = "config only"
evidence = ["device-repos/$dir", "ios27/REPORT-20261213.md"]

[storage]
state = "not started"
note = "UFS bring-up of the 17.7.11 baseline never completed; see STATUS.md 142 and BOOT-ROADMAP."
PORTING

  cat > "$OUT/$dir/README.md" <<README
# UniXNU-chenfeng27

Minimal device-repository skeleton for the Xiaomi Civi 4 Pro (chenfeng, **SM8635**)
targeting **iPhone 版 iOS 27.0.1 (24A446), iPhone17,1 / d93ap, arm64e**.

$note

## 状态（2026-12-13）

| 项 | 状态 |
|---|---|
| 目标身份（IPSW / 组件 / 内核哈希）| 已在 \`ios27/\` 校验，见 \`ios27/REPORT-20261213.md\` |
| 板级配置 | 本仓库（skeleton）|
| SM8635 平台源 | **缺失**（上游无 \`UniXNU-sm8635-common\`）|
| 设备树 | 仅有占位文件 |
| 内核编译 | 本机受四参数 \`__ptrauth\` 阻塞，见 \`ios27/TOOLCHAIN-RESEARCH.md\` |

## 用法

\`\`\`sh
cd ../UniXNU
./unixnu defconfig chenfeng27_defconfig -D ../device-repos/$dir
./unixnu fetch -D ../device-repos/$dir        # 需要 feeds.toml 里的 SoC pin
./unixnu status --json -D ../device-repos/$dir
./unixnu build kernel -D ../device-repos/$dir
\`\`\`

CI 入口是 UniXNU 的 \`macOS build\` 工作流（\`macos-26\` + Xcode 26.6），把
\`device_repository\` 指到本仓库、\`defconfig=chenfeng27_defconfig\`、\`steps=kernel\`。

## 不要做的事

- 不要把这里当成可启动配置：没有 SM8635 平台源、没有真实 userdata 几何、没有根策略。
- 不要复用 iPad 的地址、哈希或根镜像。
README

  cat > "$OUT/$dir/.gitignore" <<'GI'
out/
local.toml
*.log
GI

  cat > "$OUT/$dir/local.toml.example" <<'LOCAL'
# Copy to local.toml (ignored) for machine-specific paths.
# [kernel]
# kernel_sdk = "/path/to/iPhoneOS.sdk"
# kernel_tools = "/path/to/TOOLCHAIN/bin"
LOCAL

  touch "$OUT/$dir/package/.gitkeep"
  echo "built $OUT/$dir"
}

make_repo UniXNU-chenfeng27 SM8635 sm8635 chenfeng27 "Xiaomi Civi 4 Pro" \
  "This is the honest target: \`unixnu fetch\` stops until an SM8635 SoC feed exists."

make_repo UniXNU-chenfeng27-probe SM8635 sm8550 chenfeng27 "Xiaomi Civi 4 Pro (diagnostic stand-in)" \
  "**Diagnostic only.** It reuses the SM8550 common SoC so the arm64e kernel can actually compile
and expose toolchain/link errors. It is not bootable on SM8635 and must never be flashed."

echo
echo "=== tree ==="
find "$OUT" -type f | sed "s#$OUT/##" | sort
echo "DEVICE_REPO_SKELETON_DONE"
