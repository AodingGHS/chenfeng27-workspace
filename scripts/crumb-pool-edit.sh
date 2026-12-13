#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/crumb-pool-edit.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1

X="$HOME/UniXNU/out/chenfeng/tree/.cache/xnu-work"
cp -f "$X/osfmk/arm64/start.s" "$W/build-logs/start.s.before-pool"
cp -f "$X/osfmk/arm/pmap/pmap.h" "$W/build-logs/pmap.h.before-pool"

python3 - "$X" <<'PY'
import pathlib, sys

root = pathlib.Path(sys.argv[1])

# 1. the page-table pool really is too small for 8 GiB of owned memory
pmap = root / 'osfmk/arm/pmap/pmap.h'
text = pmap.read_text()
old = '''#elif !defined(APPLE_ARM64_ARCH_FAMILY) && !__ARM_16K_PG__
/* Native 4 KiB: two roots plus up to seven L2 pages per 6 GiB mapping.
 * The physical and virtual bases may each straddle an extra 1 GiB region.
 */
#define BOOTSTRAP_TABLE_SIZE (ARM_PGBYTES * 16)
'''
new = '''#elif !defined(APPLE_ARM64_ARCH_FAMILY) && !__ARM_16K_PG__
/* Native 4 KiB: two roots plus one L2 page per 1 GiB of mapping.  Eight GiB
 * of owned memory, with the V=P and KVA bases each straddling a 1 GiB region,
 * needs 2 + 8 + 9 = 19 pages; arm_vm_init's own bound asks for 20.  Sixteen
 * pages therefore stops the entry code in Lbootstrap_tables_exhausted (a
 * silent hang with the MMU still off), so use the ARM_LARGE_MEMORY budget of
 * 34 pages, which covers 16 GiB per mapping.
 */
#define BOOTSTRAP_TABLE_SIZE (ARM_PGBYTES * 34)
'''
assert old in text, 'native 4 KiB capacity block not found'
pmap.write_text(text.replace(old, new, 1))
print('pmap.h: BOOTSTRAP_TABLE_SIZE 16 -> 34 pages')

# 2. mark the exhaustion branch so a repeat is visible on the panel
start = root / 'osfmk/arm64/start.s'
text = start.read_text()
old = '''Lbootstrap_tables_exhausted:
	// MMU is still off. Stop with the offending cursor/end preserved for
	// the early debugger rather than corrupting memory or forging a map.
	b Lbootstrap_tables_exhausted
'''
new = '''Lbootstrap_tables_exhausted:
	// MMU is still off. Stop with the offending cursor/end preserved for
	// the early debugger rather than corrupting memory or forging a map.
	CHENFENG_CRUMB x20, 256, 0xffff, 0x00ff	// D: white, bootstrap table pool exhausted
	b Lbootstrap_tables_exhausted
'''
assert old in text, 'exhausted branch not found'
start.write_text(text.replace(old, new, 1))
print('start.s: white D crumb in Lbootstrap_tables_exhausted')
PY

echo
echo "=== patches ==="
cd "$HOME/UniXNU/out/chenfeng/tree" || exit 1
python3 scripts/save-xnu-patch.py zzzz-chenfeng-bootpt.patch osfmk/arm/pmap/pmap.h || exit 1
python3 scripts/save-xnu-patch.py zzzz-chenfeng-kcrumb.patch osfmk/arm64/start.s || exit 1
for p in zzzz-chenfeng-bootpt zzzz-chenfeng-kcrumb; do
  echo "--- $p: $(wc -l < "$HOME/UniXNU/patches/xnu/$p.patch") lines"
  git -C "$X" apply --reverse --check "$HOME/UniXNU/patches/xnu/$p.patch" && echo "    reverse-check OK"
done
echo
echo "=== the four crumb sites ==="
grep -n "CHENFENG_CRUMB" "$X/osfmk/arm64/start.s"
echo
echo "=== pmap capacity ==="
grep -n "BOOTSTRAP_TABLE_SIZE (ARM_PGBYTES" "$X/osfmk/arm/pmap/pmap.h"
echo "CRUMB_POOL_EDIT_DONE"
