#!/usr/bin/env bash
set -eu
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/restore-fixture.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
GW=$(ip route | awk '/^default/ {print $3; exit}')
export HTTP_PROXY="http://$GW:7890" HTTPS_PROXY="http://$GW:7890"
export GIT_TERMINAL_PROMPT=0
GH="$HOME/.local/bin/gh"
CI="$W/build-logs/ci-macos"

# The member-dump run (49162041048) clobbered run.log before the ci-watch fix; restore the iPad log.
"$GH" run view 49113161355 -R AodingGHS/UniXNU --log > "$CI/run.log" 2>/dev/null
grep -q 'ipados-27.0.1-24A446' "$CI/run.log" && echo "restored iPad log as run.log ($(wc -l < "$CI/run.log") lines)" \
  || echo "WARNING: run.log not the iPad log"

echo
echo "=== re-run the full suite ==="
cd "$W"
python3 -B -m unittest discover -s ios27 -p 'test_*.py' 2>&1 | tail -3
echo "RESTORE_FIXTURE_DONE"
