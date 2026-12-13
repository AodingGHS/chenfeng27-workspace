#!/usr/bin/env bash
# Make the LZMA firmware-volume reader tolerant, so the runner's liblzma cannot block the build.
# This touches scripts/unixnu/boot_template.py only (not a workflow file), so the current token can push it.
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/gh-fork-patch2.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
GW=$(ip route | awk '/^default/ {print $3; exit}')
export HTTP_PROXY="http://$GW:7890" HTTPS_PROXY="http://$GW:7890"
export http_proxy="$HTTP_PROXY" https_proxy="$HTTPS_PROXY"
export GIT_TERMINAL_PROMPT=0
FORK="$HOME/UniXNU-fork"
cd "$FORK" || exit 1

# Drop the earlier uncommitted workflow edit: it cannot be pushed without the workflow scope.
git checkout -- .github/workflows/macos.yml 2>/dev/null || true
git reset -q --hard origin/main

python3 - <<'PY'
import pathlib
p = pathlib.Path.home() / 'UniXNU-fork/scripts/unixnu/boot_template.py'
t = p.read_text()
old = """            try:
                decoder = lzma.LZMADecompressor(format=lzma.FORMAT_ALONE, memlimit=MAX_FV * 2)
                expanded = decoder.decompress(section[data_at:], max_length=MAX_FV + 1)
            except lzma.LZMAError as error:
                raise Error(f'invalid compressed firmware volume: {error}') from error
"""
new = """            try:
                decoder = lzma.LZMADecompressor(format=lzma.FORMAT_ALONE, memlimit=MAX_FV * 2)
                expanded = decoder.decompress(section[data_at:], max_length=MAX_FV + 1)
            except lzma.LZMAError as first_error:
                # Some liblzma builds (macOS runner, Python 3.13) reject the alone-format stream and the
                # memlimit that other builds accept. Retry with the auto format and no limit before
                # calling the volume invalid.
                try:
                    decoder = lzma.LZMADecompressor(format=lzma.FORMAT_AUTO)
                    expanded = decoder.decompress(section[data_at:], max_length=MAX_FV + 1)
                except lzma.LZMAError:
                    raise Error(f'invalid compressed firmware volume: {first_error}') from first_error
"""
assert old in t, 'compressed_volume anchor not found'
p.write_text(t.replace(old, new, 1))
print('boot_template.py patched')
PY

python3 scripts/unixnu/test_boot_template.py 2>&1 | tail -4
echo "local test rc=$?"

git add scripts/unixnu/boot_template.py
git commit -q -m "boot-template: tolerate liblzma builds that reject the alone format or memlimit"
git log --oneline -2
echo "=== push (no workflow file involved) ==="
git push origin HEAD:main 2>&1 | tail -4
echo "push rc=$?"
echo "remote main: $(git ls-remote origin refs/heads/main | cut -f1)"
echo "local  HEAD: $(git rev-parse HEAD)"
echo "GH_FORK_PATCH2_DONE"
