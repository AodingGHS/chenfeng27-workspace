#!/usr/bin/env bash
# The OS profile's zzz-boot-progress.patch inserts lines inside a guarded PMGR block that the
# SM8550 SoC series adds. SM8635 has no qualified power code, so ship only that guard block:
# XNU_SHENG_PMGR is never defined for this board, so the code compiles out.
set -eu
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/sm8635-context-patch.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
GW=$(ip route | awk '/^default/ {print $3; exit}')
export HTTP_PROXY="http://$GW:7890" HTTPS_PROXY="http://$GW:7890"
export http_proxy="$HTTP_PROXY" https_proxy="$HTTPS_PROXY"
export GIT_TERMINAL_PROMPT=0
SOC="$W/device-repos/UniXNU-sm8635-common"
SRC="$HOME/UniXNU/out/feeds/UniXNU-sm8550-common-d37b04b3/patches/xnu-12377/sheng-platform-power.patch"
cd "$SOC" || exit 1

python3 - "$SRC" <<'PY'
import pathlib, sys
src = pathlib.Path(sys.argv[1])
lines = src.read_text().splitlines(keepends=True)

# Take the file's diff header plus its bsd_init.c hunk only.
chunks, current = [], None
for line in lines:
    if line.startswith('diff --git '):
        if current:
            chunks.append(current)
        current = [line]
    elif current is not None:
        current.append(line)
if current:
    chunks.append(current)

bsd = None
for chunk in chunks:
    if chunk[0].startswith('diff --git a/bsd/kern/bsd_init.c'):
        bsd = chunk
        break
if bsd is None:
    raise SystemExit('bsd_init.c hunk not found in the SM8550 power patch')

intro = (
    '# Context-only patch for the iPhone 27.0.1 (24A446) OS patch series.\n'
    '#\n'
    '# That series inserts boot-progress calls inside a `#if defined(XNU_SHENG_PMGR)` block in\n'
    '# bsd_init.c, which the SM8550 SoC series adds. SM8635 has no qualified platform-power code\n'
    '# yet, so this patch contributes only the empty guarded block from that series:\n'
    '# XNU_SHENG_PMGR is not defined for this board, therefore the block (and the calls the OS\n'
    '# patch places in it) compile to nothing. Replace it with real SM8635 power code when it\n'
    '# exists; do not enable XNU_SHENG_PMGR before then.\n'
    '\n')
out = pathlib.Path('patches/xnu/sm8635-boot-progress-context.patch')
out.write_text(intro + ''.join(bsd))
print('wrote', out, len(bsd), 'lines')

series = pathlib.Path('patches/xnu/series')
series.write_text(
    '# No SM8635 kernel patches qualified yet. Do not inherit SM8550 power or SMP patches.\n'
    '#\n'
    '# sm8635-boot-progress-context.patch only supplies an empty, guarded block that the\n'
    '# iPhone 27.0.1 OS patch series expects to find; it adds no behaviour.\n'
    'sm8635-boot-progress-context.patch\n')
pathlib.Path('patches/xnu-12377/series').write_text(series.read_text())
print('series updated')
PY

sed -n '1,20p' patches/xnu/sm8635-boot-progress-context.patch
git add -A
git commit -q -m "sm8635: provide the guarded PMGR context the 24A446 OS series expects"
git push origin HEAD:main 2>&1 | tail -2
SOC_SHA=$(git rev-parse HEAD)
echo "soc commit: $SOC_SHA"

echo
echo "=== repin the device repository ==="
cd "$W/device-repos/UniXNU-chenfeng27" || exit 1
python3 - "$SOC_SHA" <<'PY'
import pathlib, sys
p = pathlib.Path('feeds.toml')
t = p.read_text()
old = [line for line in t.splitlines() if line.startswith('commit = ')]
new = f'commit = "{sys.argv[1]}"'
if old:
    t = t.replace(old[0], new)
else:
    t += new + '\n'
p.write_text(t)
print(t)
PY
git add feeds.toml
git commit -q -m "chenfeng27: pin the SM8635 context patch for the 24A446 OS series"
git push origin HEAD:main 2>&1 | tail -2
echo "device main: $(git ls-remote origin refs/heads/main | cut -f1)"
echo "SM8635_CONTEXT_PATCH_DONE"
