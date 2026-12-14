#!/usr/bin/env bash
set -eu
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/commit-firstboot2.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
GW=$(ip route | awk '/^default/ {print $3; exit}')
export HTTP_PROXY="http://$GW:7890" HTTPS_PROXY="http://$GW:7890"
export GIT_TERMINAL_PROMPT=0

mkdir -p "$W/build-logs/firstboot"
cp -f "$W/out/firstboot/unixnu.toml" "$W/build-logs/firstboot/unixnu.toml"
cp -f "$W/out/firstboot/README-firstboot.md" "$W/build-logs/firstboot/README-firstboot.md"
cp -f "$W/out/firstboot/kernel.macho.adt" "$W/build-logs/firstboot/kernel.macho.adt"
cp -f "$W/out/firstboot/vendor_boot-dryrun.img" "$W/build-logs/firstboot/" 2>/dev/null || true
ls -l "$W/build-logs/firstboot"

# update STATUS references out/firstboot -> build-logs/firstboot
python3 - <<'PY'
import pathlib
p = pathlib.Path('/mnt/e/新建文件夹 (2)/STATUS.md')
t = p.read_text(encoding='utf-8')
t = t.replace('out/firstboot/kernel.macho.adt', 'build-logs/firstboot/kernel.macho.adt')
t = t.replace('out/firstboot/unixnu.toml', 'build-logs/firstboot/unixnu.toml')
t = t.replace('out/firstboot/README-firstboot.md', 'build-logs/firstboot/README-firstboot.md')
p.write_text(t, encoding='utf-8')
print('STATUS paths updated')
PY

cd "$W"
git add STATUS.md build-logs/firstboot/
git -c user.name="chenfeng27" -c user.email="chenfeng27@localhost" commit -q -m \
  "phase3: first-screen packaging preparation (ADT, vendor_boot capacity dry-run, boot checklist)"
git push origin main 2>&1 | tail -1
echo "workspace main: $(git ls-remote origin refs/heads/main | cut -f1)"
echo "COMMIT_FIRSTBOOT2_DONE"
