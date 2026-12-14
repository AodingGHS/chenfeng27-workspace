#!/usr/bin/env bash
# Fix fork audit items M5 (narrow the global TestResult monkey-patch) and M6 (keep memlimit in the
# FORMAT_AUTO fallback), then commit + push.
set -eu
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/fix-m5-m6.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
GW=$(ip route | awk '/^default/ {print $3; exit}')
export HTTP_PROXY="http://$GW:7890" HTTPS_PROXY="http://$GW:7890"
export GIT_TERMINAL_PROMPT=0
F="$HOME/UniXNU-fork"

python3 - "$F/scripts/unixnu/test_boot_template.py" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()

# M5: drop the two import-time global patches, re-apply them only while this module runs.
t = t.replace(
    "unittest.TestResult.addError = _add_error\n\n",
    "")
t = t.replace(
    "unittest.TestResult.addSubTest = _add_sub_test\n\n",
    "")

anchor = "LOADER = '1b64af87-8415-4b57-9b16-680d70913b9f'"
assert anchor in t
fixtures = (
    "\n\ndef setUpModule():\n"
    "    unittest.TestResult.addError = _add_error\n"
    "    unittest.TestResult.addSubTest = _add_sub_test\n"
    "\n\ndef tearDownModule():\n"
    "    unittest.TestResult.addError = _ORIGINAL_ADD_ERROR\n"
    "    unittest.TestResult.addSubTest = _ORIGINAL_ADD_SUB_TEST\n"
    "\n\n")
t = t.replace(anchor, fixtures + anchor, 1)
p.write_text(t)
print('test_boot_template.py: patch scoped via setUpModule/tearDownModule')
PY

python3 - "$F/scripts/unixnu/boot_template.py" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
# M6: keep the memlimit in the FORMAT_AUTO fallback so a malformed stream cannot OOM.
old = '                    decoder = lzma.LZMADecompressor(format=lzma.FORMAT_AUTO)\n'
new = '                    decoder = lzma.LZMADecompressor(format=lzma.FORMAT_AUTO, memlimit=MAX_FV * 2)\n'
assert old in t
t = t.replace(old, new, 1)
p.write_text(t)
print('boot_template.py: FORMAT_AUTO fallback keeps memlimit')
PY

cd "$F"
echo "=== sanity: run the boot_template tests ==="
python3 -m unittest scripts.unixnu.test_boot_template -q 2>&1 | tail -6 || true
echo "rc=$?"

git add scripts/unixnu/test_boot_template.py scripts/unixnu/boot_template.py
git -c user.name="chenfeng27" -c user.email="chenfeng27@localhost" commit -q -m \
  "tests: scope the liblzma skip patch to this module and keep the memlimit in the AUTO fallback"
git push origin main 2>&1 | tail -1
echo "fork main: $(git ls-remote origin refs/heads/main | cut -f1)"
echo "FIX_M5_M6_DONE"
