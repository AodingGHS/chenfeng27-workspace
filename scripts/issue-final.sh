#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/issue-final.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
cat > "$W/ISSUE-UPSTREAM.md" <<'EOS'
# chenfeng (Xiaomi Civi 4 Pro, SM8635) — UFS bring-up report

Storage is the only blocker for booting UniXNU on this phone. Everything below was reproduced on the
device; the last section lists what still needs a decision from the project.

## 1. Kernel physical addresses are not device (bus) addresses — fixed

The kernel's physical address space starts at the Apple-style DRAM base `0x800000000`:

```
NATIVE_UFS dma dump
segment=8cbec9000 vtophys=8cbec9000 bytes=22000 wide=1
utrlba=8cbec9000 virt=0xfffffff8b52a6000
```

The bootloader's own list sits at `0xC22F1000`, so the controller needs `phys - 0x800000000`.
Programmed with the raw kernel address it fetches from memory that does not exist.

Fix (`native-ufs-dma-bias`, **decimal** — `PE_parse_boot_argn` does not parse 64-bit hex here):
subtract the base for the queue buffer, `hostContiguous()` and `hostDmaAddress()`.

## 2. The first UTRLDBR write stalls the register interface — open

With a valid bus address (`utrlba=0x0cb…`) the first write to `UTRLDBR` (`0x58`) never returns; a
probe that rings and panics *before any register read* still hangs. State at that moment:

```
cap=d5c7031f ver=000400 hcs=0000010f hce=00000001
is=00000000 ie=00000000 utrlba=0x0cb… utrldb=00000000 utrlrsr=00000001
smr=80000140 80000060 80021c00 80000040   s2cr=0 1 2 3
cb1 sctlr=00000000 cbar=00010000
```

Controller enabled, list published, SMMU stream 0x60 bypassed, UIC channel answering. Decoding CAP
with the EDK2 layout gives `Nutrs=16`, `Nutmrs=8`, `AutoHs=1`, `As64=1` — note **AutoHs**: the
controller supports auto-hibernation, and a hibernated link does not answer UTP, which would stall the
doorbell exactly like this if the bootloader armed `AHIT` (0x18).

Candidate causes, in the order this project tests them (each is a boot arg in the driver):

| # | Candidate | Probe |
|---|---|---|
| 1 | link hibernated (`AHIT` armed by the bootloader) | `native-ufs-hibexit` — write `AHIT=0`, UIC `DME_HIBERNATE_EXIT (0x18)`, wait `IS.UHXS` |
| 2 | the stop/start of the list is what breaks the controller | `native-ufs-ring` (ring the firmware's own slot, touch nothing), `native-ufs-fwcmd` (put our command in the firmware's list), `native-ufs-nostop` |
| 3 | missing task-management list (`UTMRLRSR` stays 0) | `native-ufs-tm` — UTMRLBA/U + `UTMRLRSR (0x80) = 1` |
| 4 | controller/PHY needs a full reset | `native-ufs-reset` (HCE down → `HCS.UFSHCR` → wait → HCE up) |

`native-ufs-fix=1` combines 1 and 3, which is the current best candidate.

## 3. Register map used (verified against Linux, FreeBSD, edk2 and QEMU)

```
0x18 AHIT        0x50 UTRLBA   0x54 UTRLBAU  0x58 UTRLDBR  0x5C UTRLCLR  0x60 UTRLRSR
0x70 UTMRLBA     0x74 UTMRLBAU 0x78 UTMRLDBR  0x7C UTMRLCLR 0x80 UTMRLRSR
0x90 UICCMD      0x94..0x9C UICARG1..3
CAP[3:0]=Nutrs-1  CAP[18:16]=Nutmrs-1  CAP[23]=AutoHs  CAP[24]=As64
IS bit0 UTRCS  bit5 UHXS  bit6 UHES  bit8 ULSS  bit10 UCCS
```

`RootQueue.h` already uses `0x60` correctly; the earlier suspicion that it should be `0x5C` was wrong.

## 4. Board adaptations that were needed

| Change | Why |
|---|---|
| `compatible` also accepts `qcom,ufshc` | retail DT uses the generic name |
| provider also accepts `IOPlatformDevice` | the ADT node is not an `IOPCIDevice` |
| `native-ufs-dma=1` (start from the 1-slot layout) | early boot has no pageout; a 72 KiB contiguous request blocks forever |
| SMMU stream takeover (`ownBank`) | the bootloader leaves stream `0x60` translating through CB1, which `planUfsSmmu()` rejects |
| `native-ufs-wait=3` (pure `IODelay` poll) | with `cpus=1` a timed `thread_block` is not dependable |

## 5. What the project could confirm

1. Whether `AHIT` is normally zero at hand-over on other boards (i.e. whether the hibernate theory is
   plausible at all).
2. Whether any board has ever driven UTP after an ABL hand-over **without** re-running the UIC link
   startup — and if not, whether the link startup belongs before `hostStopQueue()`.
3. Whether `hostStopQueue()` is needed at all when the firmware left no outstanding request
   (`0x58` and `0x78` both read 0); avoiding the stop would let the driver keep the firmware's list
   and only repoint `UTRLBA`.
EOS
echo "ISSUE-UPSTREAM.md: $(wc -l < "$W/ISSUE-UPSTREAM.md") lines"
echo "ISSUE_FINAL_DONE"
