#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/clean-and-build.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

TREE="$HOME/UniXNU/out/chenfeng/tree/.cache/xnu-work"
cd "$TREE" || exit 1
echo "== remove untracked files the patch series wants to create =="
git clean -fd 2>&1 | tail -5
git status --porcelain | head -5

python3 - "$TREE" <<'PYEOF'
import pathlib, sys
tree = pathlib.Path(sys.argv[1])

p = tree / "osfmk/prng/entropy.c"
s = p.read_text(encoding="utf-8")
if "CHENFENG_ENTROPY_ORDER" not in s:
    s = s.replace("#include <libkern/crypto/sha2.h>",
                  "#include <libkern/crypto/crypto_internal.h>\n#include <libkern/crypto/sha2.h>", 1)
    s = s.replace("__startup_func\nvoid\nentropy_init(void)",
                  "/* CHENFENG_ENTROPY_ORDER */\nstatic SECURITY_READ_ONLY_LATE(bool) entropy_sha512_ready;\n\n__startup_func\nvoid\nentropy_init(void)", 1)
    s = s.replace("\tSHA512_Init(&entropy_data.sha512_ctx);",
                  "\tif (__improbable(g_crypto_funcs == NULL)) {\n\t\tentropy_sha512_ready = false;\n\t} else {\n\t\tSHA512_Init(&entropy_data.sha512_ctx);\n\t\tentropy_sha512_ready = true;\n\t}", 1)
    s = s.replace("entropy_provide(size_t *entropy_size, void *entropy, __unused void *arg)\n{",
                  "entropy_provide(size_t *entropy_size, void *entropy, __unused void *arg)\n{\n\tif (__improbable(!entropy_sha512_ready)) {\n\t\t*entropy_size = 0;\n\t\treturn 0;\n\t}", 1)
    p.write_text(s, encoding="utf-8", newline="\n")
    print("entropy.c patched")

p = tree / "osfmk/prng/prng_random.c"
s = p.read_text(encoding="utf-8")
if "CHENFENG_SINGLE_PRNG" not in s:
    s = s.replace("\tassert(cpu_number() == master_cpu);\n\tassert(!prng_ready);\n",
                  "\tassert(cpu_number() == master_cpu);\n"
                  "\t/* CHENFENG_SINGLE_PRNG: keep the newest provider instead of asserting */\n"
                  "\tif (__improbable(prng_ready)) {\n"
                  "\t\tprintf(\"corecrypto: PRNG registered again, re-initialising\\n\");\n"
                  "\t}\n", 1)
    p.write_text(s, encoding="utf-8", newline="\n")
    print("prng_random.c patched")

p = tree / "bsd/kern/kern_trustcache.c"
s = p.read_text(encoding="utf-8")
old = """	/* AMFI interface needs to be available */
	if (amfi == NULL) {
		panic("amfi interface not available");
	} else if (amfi->TrustCache.version < 2) {"""
new = """	/* AMFI interface needs to be available */
	if (amfi == NULL) {
		printf("trust_cache: no AMFI interface yet; trust cache disabled\\n");
		return;
	} else if (amfi->TrustCache.version < 2) {"""
if old in s:
    print(f"kern_trustcache.c: {s.count(old)} init site(s) patched")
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

	if (amfi == NULL) {
		printf("unable to load static trust cache: AMFI interface not available\\n");
		return;
	}

	if (amfi->TrustCache.version < 1) {"""
if old_load in s:
    s = s.replace(old_load, new_load, 1)
    print("load_static_trust_cache guarded")
p.write_text(s, encoding="utf-8", newline="\n")
PYEOF

export PATH="/opt/unixnu-linux/bin:$PATH"
export UNIXNU_TOOLCHAIN=/opt/unixnu-linux
export UNIXNU_UEFI="$HOME/mu-silicium"
GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"
export CHENFENG_PMGR_FULL=1
cd "$HOME/UniXNU" || exit 1
echo "=== rebuild $(date) ==="
./unixnu build kernel -D "$HOME/UniXNU-chenfeng" --local-drivers "$HOME/chenfeng-local/drivers" -j 16 > /tmp/clean-build.log 2>&1
echo "kernel rc=$?"
grep -n "error:\|patch failed" /tmp/clean-build.log | head -5
tail -3 /tmp/clean-build.log
echo "CLEAN_AND_BUILD_DONE $(date)"
