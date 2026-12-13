#!/usr/bin/env bash
export LANG=C.UTF-8
GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"
D="$HOME/.local/bin"
mkdir -p "$D"
echo "=== latest gh release ==="
curl -sS --max-time 60 https://api.github.com/repos/cli/cli/releases/latest \
  | python3 -c "import json,sys; d=json.load(sys.stdin); print(d['tag_name']); [print(a['browser_download_url']) for a in d['assets'] if 'linux_amd64.tar.gz' in a['name']]" 2>&1 | head -5
