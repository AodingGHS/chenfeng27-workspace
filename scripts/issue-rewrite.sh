#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/issue-rewrite.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
cat > "$W/ISSUE-UPSTREAM.md" <<'EOS'
# chenfeng (Xiaomi Civi 4 Pro, SM8635) — UFS bring-up findings

Bring-up notes from running UniXNU on a Snapdragon 8s Gen 3 phone. The storage path is the only
blocker; everything below has a device-verified reproduction.

## 1. Kernel physical addresses do not equal device (bus) addresses

On this board the kernel's physical address space starts at the Apple-style DRAM base
`0x800000000`:

```
NATIVE_UFS dma dump
segment=8cbec9000 vtophys=8cbec9000 bytes=22000 wide=1
utrlba=8cbec9000 virt=0xfffffff8b52a6000
```

while the bootloader's own request list sits at `0xC22F1000`. Programming the kernel address into
`UTRLBA` makes the controller fetch from memory that does not exist and wedges its register
interface (see §2).

Fix: subtract the DRAM base once, for every buffer handed to the controller:

```c
static uint64_t gDmaBias = 0;   // from native-ufs-dma-bias (decimal!)
...
if (gDmaBias && phys > gDmaBias) phys -= gDmaBias;
```

Apply it to the queue buffer, `hostContiguous()` and `hostDmaAddress()`. Note that
`PE_parse_boot_argn` does **not** parse `0x800000000` for a 64-bit out-size here; pass
`34359738368` (decimal).

## 2. First doorbell write stalls the register interface (open)

With the bias applied (`utrlba=0x0cb…`, a valid bus address) the first write to `UTRLDB`
(`0x58`) never returns. A probe that rings the doorbell and panics *before any register read*
still shows the hung screen, so the write itself is what stalls — no interrupt, and every later
MMIO access is dead.

State at that moment (device dump):

```
cap=d5c7031f ver=000400 hcs=0000010f hce=00000001
is=00000000 ie=00000000 utrlba=0x0cb… utrldb=00000000 utrlrsr=00000001
smr=80000140 80000060 80021c00 80000040   s2cr=0 1 2 3
cb1 sctlr=00000000 cbar=00010000
```

So: controller enabled, list published (`UTRLRSR=1`), SMMU stream 0x60 bypassed with
`SCTLR=0`, UIC works (`DME_GET PA_PWRMODE` → 2, `DME_SET PA_PWRMODE` → 2 = INVALID_MIB_VALUE).
Notably this driver never programs the **task-management list** (`UTMRLBA 0x70`,
`UTMRLRSR 0x80`), which Linux's `ufshcd_make_hba_operational()` always does before the first
doorbell; that is the next thing being tested here.

## 3. Board adaptations that were needed

| Change | Why |
|---|---|
| `compatible` also accepts `qcom,ufshc` | retail DT uses the generic name |
| provider also accepts `IOPlatformDevice` | the ADT node is not an `IOPCIDevice` |
| `native-ufs-dma=1` (start from the 1-slot layout) | early boot has no pageout; a 72 KiB contiguous request blocks forever |
| SMMU stream takeover (`ownBank`) | the bootloader leaves stream `0x60` translating through CB1, and `planUfsSmmu()` rejects that as `conflicting UFS stream mapping` |
| `native-ufs-wait=3` (pure `IODelay` poll) | with `cpus=1` a timed `thread_block` is not reliable here |

## 4. Register map used (verified against Linux/FreeBSD/edk2/QEMU)

```
0x50 UTRLBA   0x54 UTRLBAU   0x58 UTRLDBR   0x5C UTRLCLR   0x60 UTRLRSR
0x70 UTMRLBA  0x74 UTMRLBAU  0x78 UTMRLDBR  0x7C UTMRLCLR  0x80 UTMRLRSR
0x90 UICCMD   0x94..0x9C UICARG1..3
```

(The repository's `RootQueue.h` already uses `0x60` correctly.)
EOS
echo "ISSUE-UPSTREAM.md: $(wc -l < "$W/ISSUE-UPSTREAM.md") lines"
echo "ISSUE_REWRITE_DONE"
