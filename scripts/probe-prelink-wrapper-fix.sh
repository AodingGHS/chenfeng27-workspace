#!/usr/bin/env bash
set -eu
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/probe-prelink-wrapper-fix.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
GW=$(ip route | awk '/^default/ {print $3; exit}')
export HTTP_PROXY="http://$GW:7890" HTTPS_PROXY="http://$GW:7890"
export http_proxy="$HTTP_PROXY" https_proxy="$HTTPS_PROXY"
export GIT_TERMINAL_PROMPT=0
cd "$W/device-repos/UniXNU-chenfeng27-probe" || exit 1

python3 - <<'PY'
import pathlib
p = pathlib.Path('scripts/prelink-logged.py')
t = p.read_text()
old = """spec = importlib.util.spec_from_file_location('emit_prelink', STOCK)
module = importlib.util.module_from_spec(spec)
spec.loader.exec_module(module)"""
new = """# The stock tool imports its sibling package `native_prelink`, so its directory has to be importable.
sys.path.insert(0, str(STOCK.parent))
spec = importlib.util.spec_from_file_location('emit_prelink', STOCK)
module = importlib.util.module_from_spec(spec)
spec.loader.exec_module(module)"""
if 'sys.path.insert(0, str(STOCK.parent))' in t:
    print('already fixed'); raise SystemExit(0)
assert old in t
p.write_text(t.replace(old, new, 1))
print('wrapper: sys.path fixed')
PY

python3 -m py_compile scripts/prelink-logged.py && echo 'wrapper compiles'
git add scripts/prelink-logged.py
git commit -q -m "probe: make the prelink wrapper import native_prelink from the kit"
git push origin HEAD:main 2>&1 | tail -2
echo "probe main: $(git ls-remote origin refs/heads/main | cut -f1)"
echo "PROBE_PRELINK_WRAPPER_FIX_DONE"
