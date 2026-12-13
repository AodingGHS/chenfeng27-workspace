#!/usr/bin/env bash
# Push everything audit-relevant:
#   1) commit + push the SoC dtsi UFS change,
#   2) create AodingGHS/chenfeng27-workspace for the workspace-level code + docs (binaries excluded).
set -eu
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/push-all.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
GW=$(ip route | awk '/^default/ {print $3; exit}')
export HTTP_PROXY="http://$GW:7890" HTTPS_PROXY="http://$GW:7890"
export http_proxy="$HTTP_PROXY" https_proxy="$HTTPS_PROXY"
export GIT_TERMINAL_PROMPT=0
GH="$HOME/.local/bin/gh"
SOC="$W/device-repos/UniXNU-sm8635-common"

echo "===== 1) SoC dtsi UFS change ====="
cd "$SOC"
git add dts/sm8635.dtsi
git -c user.name="chenfeng27" -c user.email="chenfeng27@localhost" commit -q -m \
  "sm8635: describe the UFS PHY, Apps SMMU and the ufshc iommus/phys references (all disabled)"
git push origin main 2>&1 | tail -1
echo "soc main: $(git ls-remote origin refs/heads/main | cut -f1)"

echo
echo "===== 2) workspace repository ====="
WS="$W/.workspace-repo"
rm -rf "$WS"
mkdir -p "$WS"
cd "$WS"
git init -q -b main .

cat > .gitignore <<'IGNORE'
# Huge / binary inputs: not code, not for audit.
/chenfeng-ota_full-*.zip
/out/
/build-cache/
/logs-shots/
/context-from-phone/
/device-repos/
/ios27/inputs/
/payload/payload.img
/ios27/__pycache__/
*.img
*.dtb
*.macho
*.ko
*.apk
*.ipsw
*.ipa
*.bin
*.fd
*.efi
*.a
*.pyc
*.zip
*.7z
*.tgz
*.tar
*.tar.gz
IGNORE

cat > README.md <<'EOF'
# chenfeng27 — iPhone 27.0.1 (24A446) 适配工作区

Xiaomi Civi 4 Pro（chenfeng，SM8635）上原生启动 iPhone 版 iOS 27.0.1 的移植工作区。本仓库只收录
**代码、配置与文档**（供代码审计）；固件二进制、ROM 包、内核缓存与镜像不在其中。

## 关联仓库（都已推送到 GitHub，独立维护）

| 仓库 | 作用 |
|---|---|
| [AodingGHS/UniXNU](https://github.com/AodingGHS/UniXNU) | UniXNU 的 fork（构建系统、macOS 工作流、XnuPrelink kit、OS profile）|
| [AodingGHS/UniXNU-sm8635-common](https://github.com/AodingGHS/UniXNU-sm8635-common) | SM8635 硬件描述（原厂 FDT 衍生）与补丁 |
| [AodingGHS/UniXNU-chenfeng27](https://github.com/AodingGHS/UniXNU-chenfeng27) | 目标板仓库（board.toml、DTS、iPhone OS profile、prelink 策略/工具）|
| [AodingGHS/UniXNU-chenfeng27-probe](https://github.com/AodingGHS/UniXNU-chenfeng27-probe) | 旧 SM8550 诊断替身（对照用）|

## 本仓库目录

| 路径 | 内容 |
|---|---|
| `ios27/` | 离线检查脚本（身份/内存/SM8635/配置选择/策略推导）、固件 pin、BuildManifest |
| `scripts/` | 复现与运维 shell/pwsh 脚本 |
| `*.md` | 交接手册（AI-HANDOFF*.md）、进展（STATUS.md）、各项报告 |
| `chenfeng-handoff/`, `chenfeng-mu/`, `chenfeng-m1/`, `ref-peridotPkg/` | Mu/EFI 固件与参考源码 |
| `twrp-device-tree/` | TWRP 设备树源码 |
| `chenfeng-ufs.patch` | UFS 使能补丁草案 |
| `payload/unixnu.toml` | payload 配置（不含 payload.img 二进制）|
| `build-logs/` | 文本日志（已排除 .img/.macho/.dtb 等二进制）|

## 说明

- 本仓库不含 ROM 包（`chenfeng-ota_full-*.zip`）、`out/` 构建产物、内核缓存（`ios27/inputs/`）与
  手机侧对话转录（`context-from-phone/`），均为二进制或非代码/潜在隐私内容。
- 进展与阻塞的权威记录是 `STATUS.md`；交接上下文见 `AI-HANDOFF.md`（其第 11 节是给下一个会话的指令）。
EOF

# Stage the audit-relevant tree.
git add .gitignore README.md
git add -- ./*.md
git add -- ios27 scripts chenfeng-handoff chenfeng-mu chenfeng-m1 ref-peridotPkg twrp-device-tree \
  chenfeng-ufs.patch payload/unixnu.toml build-logs
# Drop anything the ignore rules or the explicit exclusions missed.
git reset -q -- '*.img' '*.dtb' '*.macho' '*.ko' '*.apk' '*.a' '*.pyc' 2>/dev/null || true
git rm -q -r --cached ios27/__pycache__ 2>/dev/null || true

echo "=== staged summary ==="
git add -A
git status --short | wc -l
echo "files staged: $(git diff --cached --name-only | wc -l)"
echo "staged bytes: $(git diff --cached --numstat | awk '{s+=$1} END {print s}')"

git -c user.name="chenfeng27" -c user.email="chenfeng27@localhost" commit -q -m \
  "chenfeng27 workspace: iOS 27.0.1 adaptation scripts, configuration and docs"

echo
echo "=== create and push ==="
if "$GH" repo view AodingGHS/chenfeng27-workspace >/dev/null 2>&1; then
  echo "repo exists"
else
  "$GH" repo create chenfeng27-workspace --public --description \
    "chenfeng27 iPhone 27.0.1 (24A446) adaptation workspace: scripts, config and docs" 2>&1 | tail -2
fi
git remote remove origin 2>/dev/null || true
git remote add origin https://github.com/AodingGHS/chenfeng27-workspace.git
git push -u origin main 2>&1 | tail -2
echo "workspace main: $(git ls-remote origin refs/heads/main | cut -f1)"
echo "PUSH_ALL_DONE"
