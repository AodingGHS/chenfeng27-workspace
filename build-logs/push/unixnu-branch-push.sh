#!/usr/bin/env bash
set -u
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/push/unixnu-branch-push.log"
exec >"$LOG" 2>&1
echo "branch push at $(date -Iseconds)"
cd /home/sx/UniXNU

echo "=== 1) capture the DarwinBoot submodule working-tree diff as a patch ==="
mkdir -p patches/darwinboot
( cd drivers/DarwinBoot && git diff > ../../patches/darwinboot/chenfeng-handoff.patch )
wc -l patches/darwinboot/chenfeng-handoff.patch
cat > patches/darwinboot/README.md <<'EOF'
# DarwinBoot handoff patch

`drivers/DarwinBoot` is the UniXNU/DarwinBoot submodule. The chenfeng27 port
carries a working-tree change in it that cannot be committed to the submodule:
the upstream submodule repository is read-only for this fork and no writable
fork of it exists.

`chenfeng-handoff.patch` is the exact `git diff` of that working tree at the
time of this branch:

    cd drivers/DarwinBoot && git apply chenfeng-handoff.patch

Contents: reboot-to-fastboot (AOSP bootloader control block in the misc
partition) and the DarwinBreadcrumb helper.
EOF

echo
echo "=== 2) create the branch and commit ==="
git checkout -b chenfeng27/port 2>&1 | tail -2
git add -A 2>/dev/null
git status --short | head -20
git -c user.name="AodingGHS" -c user.email="aoding@users.noreply.github.com" commit -m "chenfeng27: port patches, build scripts and DarwinBoot handoff

- patches/xnu: chenfeng amfi/bringup/bzero/entry/kstack/noipi patches
  (replacing native-4k-bootstrap-capacity.patch)
- patches/darwinboot/chenfeng-handoff.patch: the DarwinBoot working-tree
  change (reboot-to-fastboot + breadcrumb) kept as a patch because the
  UniXNU/DarwinBoot submodule is read-only for this fork
- scripts: build-arm-driver.py and unixnu/payload.py edits, build-native-ufs.sh" 2>&1 | tail -3
echo "commit rc=$?"
echo "HEAD: $(git log --oneline -1)"
echo
echo "=== 3) push to the fork branch ==="
git remote remove aoding 2>/dev/null
git remote add aoding https://github.com/AodingGHS/UniXNU.git
timeout 180 git push -u aoding chenfeng27/port 2>&1 | tail -6
echo "push rc=$?"
echo
echo "=== 4) verify remote branch ==="
timeout 40 git ls-remote --heads aoding chenfeng27/port 2>&1
echo "UNIXNU_BRANCH_PUSH_DONE"
