#!/usr/bin/env bash
# P0-4: install the diag header into the staging package (with the stage enum added).
set -eu
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
O="$W/build-logs/p0-4"
S=/home/sx/chenfeng-local/p04diag
exec >"$O/header-install.log" 2>&1
python3 - "$O/UniXNUDiag.h" "$S/package/UniXNUPkg/Include/Protocol/UniXNUDiag.h" <<'PY'
import sys
src, dst = sys.argv[1], sys.argv[2]
t = open(src).read()
# add the stage enum before UNIXNU_RUN_REASON
stage = '''
//
// Stage ordinals reported in FirstFailStage.
//
typedef enum {
  UniXNUStageEntry = 1,
  UniXNUStageHob,
  UniXNUStageFdt,
  UniXNUStageChosen,
  UniXNUStageInitrd,
  UniXNUStageFormat,
  UniXNUStageLocate,
  UniXNUStageCache,
  UniXNUStageGetInfo,
  UniXNUStageScratch,
  UniXNUStageDecompress,
  UniXNUStageBlockIo,
  UniXNUStageVolume,
  UniXNUStageConfigRead,
  UniXNUStageToml,
  UniXNUStageApply,
} UNIXNU_DIAG_STAGE;

'''
t = t.replace('//\n// Reason codes for the first failing stage.\n//', stage + '//\n// Reason codes for the first failing stage.\n//')
open(dst, 'w').write(t)
print('header installed with the stage enum:', dst)
PY
grep -c 'UniXNUStageEntry' "$S/package/UniXNUPkg/Include/Protocol/UniXNUDiag.h"
echo "HEADER_INSTALL_DONE"
