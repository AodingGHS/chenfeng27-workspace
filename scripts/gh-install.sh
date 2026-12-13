#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/gh-install.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"
D="$HOME/.local/bin"
mkdir -p "$D"
TMP=$(mktemp -d /tmp/gh.XXXXXX)
echo "=== download gh 2.107.0 ==="
curl -sSL --max-time 300 -o "$TMP/gh.tar.gz" \
  https://github.com/cli/cli/releases/download/v2.107.0/gh_2.107.0_linux_amd64.tar.gz
echo "curl rc=$?"
ls -l "$TMP/gh.tar.gz"
tar xzf "$TMP/gh.tar.gz" -C "$TMP"
BIN=$(find "$TMP" -maxdepth 3 -type f -name gh | head -1)
echo "binary: $BIN"
if [ -n "$BIN" ]; then
  cp -f "$BIN" "$D/gh"
  chmod +x "$D/gh"
  "$D/gh" --version
fi
rm -rf "$TMP"
echo "GH_INSTALL_DONE"
