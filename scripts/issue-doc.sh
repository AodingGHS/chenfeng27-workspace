#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/issue-doc.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
cat > "$W/ISSUE-UPSTREAM.md" <<'EOS'
# Upstream report draft — chenfeng (Xiaomi Civi 4 Pro, SM8635 / "cliffs")

Two defects found while bringing UniXNU up on a Snapdragon 8s Gen 3 phone. Both are in the
`ShengUfs` storage path; the second one is in `RootQueue.h`, which the repository ships unchanged
from upstream.

## 1. `RootQueue.h` uses UTMRLBA (0x60) as the request-list-ready register

`hostStopQueue()` / `hostStartQueue()` program and poll **0x60**, but per UFSHCI that offset is
`UTMRLBA` — the *UTP Task Management Request List Base Address*, a 64-bit address register.
The request-list-ready register is **`UTRLRSR` at 0x5C**.

Consequences on this controller:

* `hostStartQueue()` writes `1` into `UTMRLBA` (destroying the task-management list address) and
  then "waits" by reading back the value it just wrote, so the wait always passes.
* `UTRLRSR` is never raised, so the controller never accepts a transfer request.
* The first **write to `UTRLDB` (0x58)** then never returns: the register interface stalls, no
  interrupt fires, and no read after that point completes either. On the device this shows as a
  hung kernel (colour bars) with the USB link dead.

Verified with a probe that writes the doorbell and panics *before any register read*: the panic
never runs, i.e. the write itself is what stalls.

Fix (local, `RootQueue.h`):

```c
// stop
hostWrite (0x24, 0);
hostWrite (0x5c, 0);                      // UTRLRSR = 0
if (!hostWaitRegister (0x5c, 1, 0)) { ... }

// start, after programming UTRLBA/UTRLBAU
hostWrite (0x20, gRootDiagnostic.isBefore);
hostWrite (0x5c, 1);                      // UTRLRSR = 1  (was: hostWrite (0x60, 1))
if (!hostWaitRegister (0x5c, 1, 1) || !hostWaitRegister (0x30, 3, 3)) { ... }
```

## 2. Kernel physical addresses need the platform DRAM base removed before DMA

On this board the kernel's physical addresses start at the Apple-style DRAM base
(`0x800000000`): an `IOBufferMemoryDescriptor` reports segment `0x8CBEC9000`, while the
bootloader's own request list in the controller is `0xC22F1000`. Programming the kernel address
into `UTRLBA` makes the controller fetch from memory that does not exist, which also wedges the
bus.

Fix: subtract the DRAM base once, when the DMA buffer is created:

```c
uint64_t dmaBias = 0;
if (PE_parse_boot_argn ("native-ufs-dma-bias", &dmaBias, sizeof (dmaBias)) && dmaBias && dmaBias < phys) {
  phys = phys - dmaBias;                  // 34359738368 = 0x800000000, decimal on purpose:
}                                         // PE_parse_boot_argn does not parse 64-bit hex here
```

After the bias the controller receives `0x0CBEC9000`, matching the firmware's address range.

## 3. Smaller notes for the same board

* `compatible` match must accept the generic `qcom,ufshc` (the retail DT uses it).
* The provider is an `IOPlatformDevice`, not an `IOPCIDevice`.
* The prelinked bootloader already maps stream `0x60` to context bank 1 in *translation* mode, so
  `planUfsSmmu()` rejects the boot with `conflicting UFS stream mapping`; taking that bank over
  (`ownBank`) and disabling translation works.
* Early boot has no pageout, so a 72 KiB contiguous DMA request blocks forever; starting from the
  1-slot layout (`build/native-ufs` `native-ufs-dma=1`) avoids it.
* DME channel works (UIC); `DME_SET PA_PWRMODE=0x10` returns code 2 (`INVALID_MIB_VALUE`), so the
  attribute id is valid but that gear is unsupported by this device.

## Reproduce

```
unixnu boot … native-ufs-root=1 native-ufs-dma=1 native-ufs-wait=3 native-ufs-dma-bias=34359738368
```

`native-ufs-wait=3` forces a pure `IODelay` poll (no `thread_block`), which is required on this
board because `cpus=1` timing is unreliable for timed sleeps.
EOS
echo "ISSUE-UPSTREAM.md: $(wc -l < "$W/ISSUE-UPSTREAM.md") lines"
echo "ISSUE_DOC_DONE"
