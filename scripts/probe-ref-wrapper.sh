#!/usr/bin/env bash
# Add a wrapper that runs the stock fileset-reference builder and prints its inner log on failure,
# so the next CI run reveals the real linker error instead of only "exit 2".
set -eu
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/probe-ref-wrapper.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
GW=$(ip route | awk '/^default/ {print $3; exit}')
export HTTP_PROXY="http://$GW:7890" HTTPS_PROXY="http://$GW:7890"
export http_proxy="$HTTP_PROXY" https_proxy="$HTTPS_PROXY"
export GIT_TERMINAL_PROMPT=0
REPO="$W/device-repos/UniXNU-chenfeng27-probe"

cat > "$REPO/scripts/fileset-reference-logged.py" <<'PY'
#!/usr/bin/env python3
"""Run the stock fileset-reference builder and surface its inner build log on failure.

The stock script runs a RELEASE-configured XNU build in an isolated snapshot directory and only
prints "RELEASE reference exit 2 log <path>". The CI job uploads $WORK/logs only, never that
snapshot directory, so a failure there is invisible. This wrapper runs the same implementation
and, when it fails, prints the tail of the snapshot log to standard output.
"""
import importlib.util
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
STOCK = HERE / 'build-fileset-release-reference.py'
if not STOCK.is_file():
    raise SystemExit(f'stock builder missing: {STOCK}')

spec = importlib.util.spec_from_file_location('fileset_reference', STOCK)
module = importlib.util.module_from_spec(spec)
spec.loader.exec_module(module)

try:
    module.main()
except SystemExit as exit_signal:
    code = exit_signal.code or 0
    if code:
        root = Path('build/xnu/fileset-reference')
        logs = sorted(root.glob('*/snapshot-build.log'), key=lambda p: p.stat().st_mtime)
        print(f'fileset reference failed with exit {code}; inner logs: {len(logs)}')
        for log in logs[-1:]:
            print(f'===== tail of {log} =====')
            lines = log.read_text(errors='replace').splitlines()
            for line in lines[-80:]:
                print(line)
            print('===== end of inner log =====')
    raise
PY
chmod +x "$REPO/scripts/fileset-reference-logged.py"

python3 - "$REPO/board.toml" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
old = '"build-fileset-release-reference.py --tree . --lto",'
new = '"fileset-reference-logged.py --tree . --lto",'
if new in t:
    print('already wrapped'); raise SystemExit(0)
assert old in t
p.write_text(t.replace(old, new, 1))
print('archives now call the logged wrapper')
PY

cd "$REPO"
python3 -m py_compile scripts/fileset-reference-logged.py && echo "wrapper compiles"
grep -n 'fileset-reference' board.toml
git add -A
git commit -q -m "probe: report the RELEASE reference build's inner log when it fails"
git push origin HEAD:main 2>&1 | tail -2
echo "probe main: $(git ls-remote origin refs/heads/main | cut -f1)"
echo "PROBE_REF_WRAPPER_DONE"
