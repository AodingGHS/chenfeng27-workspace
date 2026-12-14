#!/usr/bin/env bash
set -eu
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/private-workflow.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
GW=$(ip route | awk '/^default/ {print $3; exit}')
export HTTP_PROXY="http://$GW:7890" HTTPS_PROXY="http://$GW:7890"
export GIT_TERMINAL_PROMPT=0
GH="$HOME/.local/bin/gh"
F="$HOME/UniXNU-fork"
WF="$F/.github/workflows/macos.yml"

python3 - "$WF" <<'PY'
import sys
p = sys.argv[1]
t = open(p).read()
if 'Upload the built kernel (private mirror only)' in t:
    print('upload step already present'); raise SystemExit(0)
anchor = "      - name: Build userdata\n"
assert anchor in t, 'anchor missing'
step = (
    "      - name: Upload the built kernel (private mirror only)\n"
    "        # PRIVATE REPOSITORY ONLY: carries the built binary so the local machine can validate the\n"
    "        # first-screen packaging. retention-days 1; delete the artifact as soon as it is downloaded.\n"
    "        if: always() && steps.kernel.outcome == 'success'\n"
    "        uses: actions/upload-artifact@cf430e030ddbb5b0abf93d22962f4752f3646cd9 # v7.0.2\n"
    "        with:\n"
    "          name: kernel-macho\n"
    "          path: ${{ steps.check.outputs.work }}/kernel/kernel.macho\n"
    "          retention-days: 1\n"
    "          if-no-files-found: error\n"
    "\n")
t = t.replace(anchor, step + anchor, 1)
open(p, 'w').write(t)
print('upload step inserted')
PY

cd "$F"
echo "=== commit (private only) ==="
git add .github/workflows/macos.yml
git -c user.name="chenfeng27" -c user.email="chenfeng27@localhost" commit -q -m \
  "PRIVATE MIRROR ONLY: temporarily upload the built kernel artifact (retention 1 day)"
SHA=$(git rev-parse HEAD)
echo "private commit: $SHA"
git push -u private-build HEAD:main 2>&1 | tail -2
echo "private main: $(git ls-remote private-build refs/heads/main | cut -f1)"
echo "public main (must be unchanged): $(git ls-remote origin refs/heads/main | cut -f1)"

echo
echo "=== dispatch on the private repository ==="
"$GH" workflow run "macOS build" -R AodingGHS/UniXNU-private-build \
  -f device_repository=AodingGHS/UniXNU-chenfeng27 \
  -f device_ref=main \
  -f defconfig=chenfeng27_defconfig \
  -f steps=kernel \
  -f xcode=26.6 2>&1 | tail -1
sleep 12
"$GH" run list -R AodingGHS/UniXNU-private-build --limit 2 --json databaseId,status,displayTitle \
  --jq '.[] | "\(.databaseId)  \(.status)  \(.displayTitle)"'
echo "PRIVATE_WORKFLOW_DONE"
