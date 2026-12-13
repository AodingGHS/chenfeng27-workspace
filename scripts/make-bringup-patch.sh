#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/make-bringup-patch.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

TREE="$HOME/UniXNU/out/chenfeng/tree/.cache/xnu-work"
cd "$TREE" || exit 1
git checkout -- . 2>/dev/null
git clean -fd >/dev/null 2>&1

python3 - "$TREE" <<'PYEOF'
import pathlib, sys
tree = pathlib.Path(sys.argv[1])

# 1. entropy
p = tree / "osfmk/prng/entropy.c"
s = p.read_text(encoding="utf-8")
if "CHENFENG_ENTROPY_ORDER" not in s:
    s = s.replace("#include <libkern/crypto/sha2.h>",
                  "#include <libkern/crypto/crypto_internal.h>\n#include <libkern/crypto/sha2.h>", 1)
    s = s.replace("__startup_func\nvoid\nentropy_init(void)",
                  "/* CHENFENG_ENTROPY_ORDER: the source corecrypto provider calls\n"
                  " * register_and_init_prng() before it registers g_crypto_funcs, so the\n"
                  " * first SHA512 calls have no dispatch table. */\n"
                  "static SECURITY_READ_ONLY_LATE(bool) entropy_sha512_ready;\n\n"
                  "__startup_func\nvoid\nentropy_init(void)", 1)
    s = s.replace("\tSHA512_Init(&entropy_data.sha512_ctx);",
                  "\tif (__improbable(g_crypto_funcs == NULL)) {\n"
                  "\t\tentropy_sha512_ready = false;\n"
                  "\t} else {\n"
                  "\t\tSHA512_Init(&entropy_data.sha512_ctx);\n"
                  "\t\tentropy_sha512_ready = true;\n"
                  "\t}", 1)
    s = s.replace("entropy_provide(size_t *entropy_size, void *entropy, __unused void *arg)\n{",
                  "entropy_provide(size_t *entropy_size, void *entropy, __unused void *arg)\n{\n"
                  "\tif (__improbable(!entropy_sha512_ready)) {\n"
                  "\t\t*entropy_size = 0;\n"
                  "\t\treturn 0;\n"
                  "\t}", 1)
    p.write_text(s, encoding="utf-8", newline="\n")

# 2. prng re-init
p = tree / "osfmk/prng/prng_random.c"
s = p.read_text(encoding="utf-8")
if "CHENFENG_SINGLE_PRNG" not in s:
    s = s.replace("\tassert(cpu_number() == master_cpu);\n\tassert(!prng_ready);\n",
                  "\tassert(cpu_number() == master_cpu);\n"
                  "\t/* CHENFENG_SINGLE_PRNG: the source provider registers during EARLY_BOOT\n"
                  "\t * and the original corecrypto kext registers again at its kmod_start.\n"
                  "\t * Keep the newest provider instead of asserting. */\n"
                  "\tif (__improbable(prng_ready)) {\n"
                  "\t\tprintf(\"corecrypto: PRNG registered again, re-initialising\\n\");\n"
                  "\t}\n", 1)
    p.write_text(s, encoding="utf-8", newline="\n")

# 3. trust cache tolerance
p = tree / "bsd/kern/kern_trustcache.c"
s = p.read_text(encoding="utf-8")
old = """	/* AMFI interface needs to be available */
	if (amfi == NULL) {
		panic("amfi interface not available");
	} else if (amfi->TrustCache.version < 2) {"""
new = """	/* AMFI interface needs to be available */
	if (amfi == NULL) {
		/* CHENFENG_NO_AMFI_TRUSTCACHE: AMFI registers after these initialisers
		 * in this boot order; skip the runtime instead of halting. */
		printf("trust_cache: no AMFI interface yet; trust cache disabled\\n");
		return;
	} else if (amfi->TrustCache.version < 2) {"""
s = s.replace(old, new)
old_load = """	/* Nothing to do when the runtime isn't set */
	if (trust_cache_rt == NULL) {
		return;
	}

	if (amfi->TrustCache.version < 1) {"""
new_load = """	/* Nothing to do when the runtime isn't set */
	if (trust_cache_rt == NULL) {
		return;
	}

	/* CHENFENG_NO_AMFI_LOAD: nothing can load the static cache without AMFI. */
	if (amfi == NULL) {
		printf("unable to load static trust cache: AMFI interface not available\\n");
		return;
	}

	if (amfi->TrustCache.version < 1) {"""
if old_load in s:
    s = s.replace(old_load, new_load, 1)
p.write_text(s, encoding="utf-8", newline="\n")

# 4. PMGR bridge as EARLY_BOOT startup
p = tree / "osfmk/arm64/loose_ends.c"
s = p.read_text(encoding="utf-8")
if "CHENFENG_PMGR_EARLY" not in s:
    s += """

#if defined(XNU_SHENG_PMGR) && XNU_SHENG_PMGR
#include <kern/startup.h>
extern void sheng_pmgr_run(void);
static boolean_t sheng_pmgr_ran = FALSE;

/* CHENFENG_PMGR_EARLY: the original AMFI kext starts before bsd_init and will
 * not register its interface while the PMGR bridge is missing, so run the
 * bridge as an EARLY_BOOT startup. */
void
sheng_pmgr_run_once(void)
{
	if (!sheng_pmgr_ran) {
		sheng_pmgr_ran = TRUE;
		sheng_pmgr_run();
	}
}
STARTUP(EARLY_BOOT, STARTUP_RANK_FIRST, sheng_pmgr_run_once);
#endif
"""
    p.write_text(s, encoding="utf-8", newline="\n")
print("edits applied")
PYEOF

echo "== capture the diff =="
git diff > /tmp/chenfeng-bringup.patch
wc -l /tmp/chenfeng-bringup.patch
git diff --stat | tail -8

DEST="$HOME/UniXNU/patches/xnu/zzzz-chenfeng-bringup.patch"
cp /tmp/chenfeng-bringup.patch "$DEST"
ls -l "$DEST"
echo "MAKE_BRINGUP_PATCH_DONE"
