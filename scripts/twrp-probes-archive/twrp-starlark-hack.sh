#!/usr/bin/env bash
# No `set -u`. Bypass the AOSP-14 starlark release-config step: rbcrun is not
# shipped in this tree's prebuilts, so generate an empty results file instead.
OUT="/mnt/e/新建文件夹 (2)/build-logs/probe.txt"
{
  cd "$HOME/twrp" || exit 0
  echo "time: $(date -Is)"
  echo "--- rbcrun anywhere? ---"
  find prebuilts -maxdepth 4 -name 'rbcrun*' 2>/dev/null | head -3 || echo none
  echo "--- starlark_results references ---"
  grep -rn 'starlark_results' build/make/core/release_config.mk | head -5
  echo "--- patching run-starlark ---"
  python3 - <<'PY'
import re
p = 'build/make/core/release_config.mk'
s = open(p).read()
old = '$(call run-starlark,$(OUT_DIR)/release_config_entrypoint.scl,$(OUT_DIR)/release_config_entrypoint.scl,--allow_external_entrypoint)'
new = '$(shell mkdir -p $(OUT_DIR)/starlark_results; : > $(OUT_DIR)/starlark_results/out_release_config_entrypoint.scl.mk)'
if old in s:
    s = s.replace(old, new)
    open(p, 'w').write(s)
    print('patched')
else:
    print('pattern not found')
PY
  grep -n 'starlark_results/out_release' build/make/core/release_config.mk | head -3
  echo "--- lunch ---"
  source build/envsetup.sh >/dev/null 2>&1
  lunch twrp_chenfeng-ap2a-eng 2>&1 | tail -10
  echo "P=[$TARGET_PRODUCT] R=[$TARGET_RELEASE] V=[$TARGET_BUILD_VARIANT]"
} > "$OUT" 2>&1
