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

## 2. Stopping the request list breaks this controller (root cause, 2026-12-12)

Three probes isolate the variable. All of them run in the same bring-up, differ only in whether
`UTRLRSR (0x60)` was cleared first, and all use the same descriptor preparation code:

| Probe | Order | Doorbell? | Result on the device |
|---|---|---|---|
| `native-ufs-ring=2` | **before** any stop, on the bootloader's list | yes | write and read-back both return; `db=1` |
| `native-ufs-stage=1` | after the stop/start, descriptor preparation only | **no** | `stage1: descriptor prepared …` — normal |
| `native-ufs-stage=2`, and every full submit | after the stop/start | yes | hangs: colour bars, no panic |

So the wedge is not the doorbell write, not the `IS` read, not the completion poll, and not the
timer: **clearing `UTRLRSR` to stop the request list puts this controller in a state where the next
`UTRLDBR` write stalls the register interface permanently.** Reproducing that single write is enough;
everything after it (including plain `mach_absolute_time()` reads through `IODelay`) stops returning.

Workarounds tried on the device, in order of preference:

1. **Adopt the bootloader's list** (`native-ufs-adopt`): do not call the stop or the start at all, keep
   `UTRLBA/UTRLRSR` untouched, and place our UTRDs in the published page (the UCDs and data areas can
   stay in our own DMA buffer, whose bus addresses the descriptors carry). Mapped through
   `bus + dram_base` and treated as uncached.
2. **Do not read `IS` while waiting** (`native-ufs-nois`): completion is decided from the `OCS` word in
   memory, which avoids one more unverified read after the doorbell.
3. **Iteration-bounded polling** (`native-ufs-pollcap`, default 1 000 000): `mach_absolute_time()` is not
   dependable here, so the deadline alone cannot bound the loop.

A project question follows from this: the driver stops the list to take it over
(`hostStopQueue`). On this board that is fatal. Is a takeover without the stop acceptable — i.e. keep
the firmware's `UTRLBA` and only place our descriptors in it — or does another board require the
stop?

The rest of the state at hand-over, read before any write of ours: `cap=d5c7031f` (`Nutrs=16`,
`Nutmrs=8`, `AutoHs=1`, `As64=1`), `hcs=0000010f`, `hce=00000001`, `is=00000000`, `ie=00000000`,
`utrlba=0xc22f1000`, `utrlrsr=00000001`. SMMU stream `0x60` is bypassed (`s2cr=1`, `cb1 sctlr=0`,
`cbar=00010000`); UIC answers (`DME_GET PA_PWRMODE` → 2, `DME_SET` → 2 = INVALID_MIB_VALUE).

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
