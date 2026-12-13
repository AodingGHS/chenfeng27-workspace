#!/usr/bin/env bash
# Override [kernel.prelink] tool with a wrapper that runs the stock prelink and then dumps every
# missing/stubbed site from its record, so one CI run reveals the whole set instead of one site.
set -eu
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/probe-prelink-wrapper.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
GW=$(ip route | awk '/^default/ {print $3; exit}')
export HTTP_PROXY="http://$GW:7890" HTTPS_PROXY="http://$GW:7890"
export http_proxy="$HTTP_PROXY" https_proxy="$HTTPS_PROXY"
export GIT_TERMINAL_PROMPT=0
REPO="$W/device-repos/UniXNU-chenfeng27-probe"
cd "$REPO" || exit 1

cat > scripts/prelink-logged.py <<'PY'
#!/usr/bin/env python3
"""Run the stock XnuPrelink tool and report every missing/stubbed site it recorded.

`unixnu prelink` builds its command from [kernel.prelink].tool, so pointing that at this wrapper
runs the same implementation with the same arguments. The stock tool writes a record next to
--output; the regression check stops at the first gap, but the record lists all of them, and this
wrapper prints that list so a board can write its policy in one pass.
"""
import importlib.util
import json
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
TREE = HERE.parent
STOCK = TREE / 'kits/XnuPrelink/emit_prelink.py'
if not STOCK.is_file():
    raise SystemExit(f'stock prelink tool missing: {STOCK}')

output = None
for index, argument in enumerate(sys.argv[1:]):
    if argument == '--output' and index + 2 <= len(sys.argv) - 1:
        output = Path(sys.argv[index + 2])
    elif argument.startswith('--output='):
        output = Path(argument.split('=', 1)[1])

spec = importlib.util.spec_from_file_location('emit_prelink', STOCK)
module = importlib.util.module_from_spec(spec)
spec.loader.exec_module(module)

try:
    module.main()
finally:
    if output is not None:
        record = output.with_suffix('.json')
        if record.is_file():
            data = json.loads(record.read_text())
            slide = int(data.get('collection_slide', '0'), 16)
            print(f'===== prelink record: {record} =====')
            for kind in ('missing', 'stubbed'):
                for owner, targets in sorted(data.get(kind, {}).items()):
                    for target, count in sorted(targets.items()):
                        original = hex((int(target, 16) - slide) & ((1 << 64) - 1))
                        print(f'{kind}\t{owner}\t{original}\t{count}')
            print('===== end of prelink record =====')
        else:
            print(f'prelink record not written: {record}')
PY
chmod +x scripts/prelink-logged.py
python3 -m py_compile scripts/prelink-logged.py && echo 'wrapper compiles'

python3 - <<'PY'
import pathlib
p = pathlib.Path('board.toml')
t = p.read_text()
needle = '"regression_policy" = "kits/chenfeng27/prelink-regression.json"'
if '"tool" = "scripts/prelink-logged.py"' in t:
    print('tool already overridden'); raise SystemExit(0)
assert needle in t
t = t.replace(needle,
              ('"tool" = "scripts/prelink-logged.py"\n'
               '# that wrapper runs kits/XnuPrelink/emit_prelink.py and dumps the full record\n'
               + needle), 1)
p.write_text(t)
print('board.toml: prelink tool overridden by the logged wrapper')
PY

python3 - <<'PY'
import tomllib, pathlib
d = tomllib.loads(pathlib.Path('board.toml').read_text())
print('kernel.prelink:', d['kernel']['prelink'])
PY

git add -A
git commit -q -m "probe: dump the whole prelink record so the regression policy can be written in one pass"
git push origin HEAD:main 2>&1 | tail -2
echo "probe main: $(git ls-remote origin refs/heads/main | cut -f1)"
echo "PROBE_PRELINK_WRAPPER_DONE"
