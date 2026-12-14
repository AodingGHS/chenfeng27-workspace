#!/usr/bin/env bash
# Package the two repositories as clean source archives (git archive at HEAD).
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/package-repos.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
GW=$(ip route | awk '/^default/ {print $3; exit}')
export HTTP_PROXY="http://$GW:7890" HTTPS_PROXY="http://$GW:7890"
export GIT_TERMINAL_PROMPT=0

DIST="$W/dist"
mkdir -p "$DIST"

for repo in UniXNU-sm8635-common UniXNU-chenfeng27; do
  path="$W/device-repos/$repo"
  echo "===== $repo ====="
  echo "HEAD:    $(git -C "$path" rev-parse HEAD)"
  echo "status:  $(git -C "$path" status --porcelain | wc -l) uncommitted files"
  git -C "$path" status --short | head -10
  short=$(git -C "$path" rev-parse --short HEAD)

  echo "-- writing $DIST/${repo}-${short}.tar.gz"
  git -C "$path" archive --format=tar.gz --prefix="${repo}/" -o "$DIST/${repo}-${short}.tar.gz" HEAD
  echo "-- writing $DIST/${repo}-${short}.zip"
  git -C "$path" archive --format=zip --prefix="${repo}/" -o "$DIST/${repo}-${short}.zip" HEAD
done

echo
echo "=== produced archives ==="
ls -l "$DIST"
echo
echo "=== checksums ==="
sha256sum "$DIST"/*.tar.gz "$DIST"/*.zip 2>/dev/null
echo
echo "=== archive contents (file counts) ==="
for a in "$DIST"/*.tar.gz; do echo "$a : $(tar -tzf "$a" | wc -l) entries"; done
for a in "$DIST"/*.zip; do echo "$a : $(unzip -l "$a" 2>/dev/null | tail -1)"; done
echo "PACKAGE_REPOS_DONE"
