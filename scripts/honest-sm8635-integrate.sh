#!/usr/bin/env bash
# Point the honest chenfeng27 repository at the real SM8635 shared support that exists under
# WaLymT/UniXNU-sm8635-common, and include its dtsi and config fragment the way peridot does.
set -eu
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/honest-sm8635-integrate.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
GW=$(ip route | awk '/^default/ {print $3; exit}')
export HTTP_PROXY="http://$GW:7890" HTTPS_PROXY="http://$GW:7890"
export http_proxy="$HTTP_PROXY" https_proxy="$HTTPS_PROXY"
export GIT_TERMINAL_PROMPT=0
REPO="$W/device-repos/UniXNU-chenfeng27"
SOC_SHA="e5e55fc06ba1e4c03fef51c96b997b5a587053f8"
cd "$REPO" || exit 1

cat > feeds.toml <<FEEDS
# SoC and component sources fetched by \`unixnu fetch\`.
#
# The SM8635 shared support lives under its author's account, not the UniXNU
# organisation: https://github.com/WaLymT/UniXNU-sm8635-common (checked 2026-12-13).
[[source]]
kind = "soc"
name = "sm8635"
git = "https://github.com/WaLymT/UniXNU-sm8635-common.git"
commit = "$SOC_SHA"
FEEDS

python3 - <<'PY'
import pathlib
b = pathlib.Path('board.toml')
t = b.read_text()
old = '"config_fragments" = ["arch:configs/common.config", "os:configs/ipados.config"]'
new = ('"config_fragments" = ["arch:configs/common.config", "soc:configs/sm8635.config", '
       '"os:configs/ipados.config"]')
if new in t:
    print('config_fragments already include the SoC fragment')
else:
    assert old in t, 'config_fragments anchor'
    t = t.replace(old, new, 1)
    b.write_text(t)
    print('config_fragments: soc:configs/sm8635.config added')
PY

cat > dts/chenfeng27.dts <<'DTS'
// SPDX-License-Identifier: BSD-3-Clause
// Xiaomi Civi 4 Pro (chenfeng), Qualcomm SM8635 "cliffs".
//
// The shared resources come from the SoC repository's sm8635.dtsi; this file only
// enables what this board wires up. Consulted sources for the board values:
// the device's stock device tree and the Mu-chengfeng memory map (TODO: copy them
// into dts/vendor/ and cite exact paths once the files are staged).
/dts-v1/;
/include/ "sm8635.dtsi"

/ {
    model = "Xiaomi Civi 4 Pro";
    compatible = "xiaomi,chenfeng", "qcom,cliffs-mtp", "qcom,cliffs", "qcom,sm8635";

    chosen {
        // The loader supplies the boot arguments.
    };

    memory@80000000 {
        device_type = "memory";
        reg = <0 0x80000000 0 0x100000000>;
    };
};
DTS

git add -A
git commit -q -m "chenfeng27: use the real SM8635 shared support (WaLymT/UniXNU-sm8635-common)"
git push origin HEAD:main 2>&1 | tail -2
echo "honest main: $(git ls-remote origin refs/heads/main | cut -f1)"
echo
echo "=== board.toml kernel section ==="
sed -n '/^\["kernel"\]/,/^\["firmware"\]/p' board.toml
echo "=== feeds.toml ==="
cat feeds.toml
echo "HONEST_SM8635_INTEGRATE_DONE"
