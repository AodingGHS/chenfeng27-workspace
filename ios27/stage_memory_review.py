"""Prepare only the isolated build's loader entry. No USB or phone operations."""
import hashlib
import json
from pathlib import Path
import shutil
import sys

root = Path(__file__).resolve().parents[1]
audit = json.loads((root/"build-logs/sm8635/memory.json").read_bytes())
driver = Path(sys.argv[1]).resolve()
source = driver/"DarwinBoot.c"
mr3 = sys.argv[2:] == ["--mr3"]
mr2 = mr3 or sys.argv[2:] == ["--mr2"]
if (not driver.is_relative_to(Path.home()/"chenfeng-local") or
        not driver.parents[3].name.startswith("memreview.") or
        source.is_symlink() or source.stat().st_nlink != 1):
    raise ValueError("use the isolated WSL staging tree")
fixed = audit["fixed"]
labels = ["HYP", "SYNC", "QDSS", "XBL-DT", "DSM", "WLAN", "TRUSTUI", "OEM", "LLCC"]
names = ["hyp_mem_database_region","global_sync_region","qdss_apps_region","xbl_ramdump_region",
         "dsm_partition_1_region","wlan_msa_region","trust_ui_vm_region","oem_vm_region","llcc_lpi_region"]
outside = [r for r in fixed if r["coverage"] == "none"]
if ([r["name"].split("@")[0] for r in outside] != names or len(fixed) != 47 or
        audit["audit"]["fixed_overlaps"] or audit["audit"]["partially_outside"]):
    raise ValueError("review the updated memory table")
def span(r):
    return int(r["start"],16),int(r["end_exclusive"],16)
def select(name):
    row, = [r for r in fixed if r["name"] == name]
    return span(row)
mu = audit["audit"]["mu_static_ddr"]
xbl, = [span(r) for r in mu if r["name"] == "XBL_Ramdump"]
visible = [span(r) for r in outside] + [select("ramoops_region"),xbl,select("splash_region"),
          span(audit["audit"]["historical_21H461"]["efi_type4"]),
          span(audit["audit"]["historical_21H461"]["xnu_span"])]
labels += ["RAMOOPS","XBL-MU","SPLASH","OLD-EFI","OLD-XNU"]
if mr2:
    data = json.loads((root/"build-logs/sm8635/android-20261214/root-memory.json").read_bytes())
    if data["stock_report_sha256"] != hashlib.sha256((root/"build-logs/sm8635/memory.json").read_bytes()).hexdigest():
        raise ValueError("revalidate Android capture")
    demura, = [span(r) for r in mu if r["name"]=="Display_Demura"]
    visible.append(demura)
    for name in ("linux,cma","qseecom_ta_region"):
        interval, = [span(r) for r in data["rows"] if r["name"]==name]
        visible.append(interval)
    labels += ["DEMURA","AND-CMA","AND-TA"]
rows = visible + [span(r) for r in fixed if span(r) not in visible]
if len(rows) != (53 if mr2 else 50) or len(labels) != len(visible):
    raise ValueError("review range count")
lines = [f"#define MR_COUNT {len(rows)}",f"#define MR_VISIBLE {len(labels)}",
         "STATIC CONST UINT64 mMrRows[MR_COUNT][2] = {"]
lines.extend("  {0x%XULL, 0x%XULL}," % (a,b) for a,b in rows)
lines += ["};","#ifndef MR_HOST","STATIC CONST CHAR16 * CONST mMrNames[MR_VISIBLE] = {",
          ", ".join('L"'+v+'"' for v in labels),"};","#endif"]
(driver/"MemoryReviewRows.inc").write_text("\n".join(lines)+"\n")
shutil.copyfile(root/"ios27/MemoryReview.inc",driver/"MemoryReview.inc")
raw = source.read_text()
if mr2:
    # Work only on a private copy. The MR1 package is a symlink to a real checkout.
    work = driver.parents[3]
    lib = (work/"package/UniXNUPkg/Library/UniXNULib").resolve()
    main = lib/"Main.c"
    if not lib.is_relative_to(work) or main.is_symlink() or main.stat().st_nlink != 1:
        raise ValueError("a private UniXNULib copy is required")
    for file in ("BootVideo.h","DiagFont.h","MemoryReviewRows.inc"):
        shutil.copyfile(driver/file,lib/file)
    helpers = raw[raw.index("STATIC\nEFI_STATUS\nGetMap ("):raw.index("// End of the run of EfiConventionalMemory")]
    helpers += raw[raw.index('#include "DiagFont.h"'):raw.index("STATIC\nEFI_STATUS\nAllocateWindow (")]
    review = (driver/"MemoryReview.inc").read_text().replace("MR1","MR2").replace("TABLE - HOLD","TABLE - MENU IN 120s")
    review = review.replace('    Print (L"MR2 INVALID', '    if (Map != NULL) { FreePool (Map); }\n    Print (L"MR2 INVALID')
    review = review.replace("  for (I = MR_VISIBLE;", "  FreePool (Map);\n  for (I = MR_VISIBLE;")
    if mr3:
        if labels[13] != "OLD-XNU" or visible[13] != (0x8c007c000, 0xac007c000):
            raise ValueError("review updated observation window")
        review = "#define MR3 1\n"+review+"\n"+(root/"ios27/MemoryEdges.inc").read_text()
    (lib/"Mr2.inc").write_text('#include "BootVideo.h"\n'+helpers+review)
    text = main.read_text()
    init = "  UniXNUUiInit (&Config, &Ui);"
    if text.count(init)!=1 or text.count("  Countdown = TRUE;")!=1:
        raise ValueError("menu implementation changed")
    text = text.replace('#include "Internal.h"', '#include "Internal.h"\n#include "Mr2.inc"')
    text = text.replace(init,init+"\n  MrShow ();\n  for (Index = 0; Index < 120; ++Index) { gBS->Stall (1000000); }")
    text = text.replace("  Countdown = TRUE;","  Countdown = FALSE;")
    assert text.index("MrShow ();") < text.index("UniXNUMenuRun (")
    main.write_text(text)
    print("MR3 before menu" if mr3 else "MR2 before menu", list(zip(labels,visible)))
    sys.exit(0)
at = "STATIC\nEFI_STATUS\nEFIAPI\nBoot ("
if raw.count(at)!=1 or raw.count("  (VOID)This;")!=1:
    raise ValueError("loader entry changed")
raw = raw.replace(at, '#include "MemoryReview.inc"\n\n'+at)
raw = raw.replace("  (VOID)This;", """  (VOID)This;
  MrShow ();
  for (;;) { gBS->Stall (500000); }
""")
source.write_text(raw)
print("MR1",[(label,hex(a),hex(b)) for label,(a,b) in zip(labels,visible)])
print("MR1 source",hashlib.sha256(source.read_bytes()).hexdigest())
