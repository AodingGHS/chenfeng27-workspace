#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/issue-update-2.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
python3 - <<'PY'
import pathlib
w = pathlib.Path('/mnt/e/新建文件夹 (2)')
p = w / 'ISSUE-UPSTREAM.md'
t = p.read_text(encoding='utf-8')

old_start = t.find('## 2. The first UTRLDBR write stalls the register interface — open')
old_end = t.find('## 3. Register map used')
assert old_start > 0 and old_end > old_start
new_section = '''## 2. Doorbell writes return, but the completion poll never ends — open

**Correction of an earlier conclusion.** A probe that writes `UTRLDBR (0x58)` and then reads the
same register back **does return**, and the register reports bit 0 still set:

```
NATIVE_UFS ring2: db=1 hcs=0000010f utrlsr=00000001
```

So the write is accepted by the bus. What follows is the real problem: the command never completes
and the driver's poll never ends, which on this board shows as the colour-bar screen with **no
panic**.

Removing every `IS (0x20)` read from the wait path (`native-ufs-nois`, completion detected from the
`OCS` word in memory) does **not** change the outcome, and neither does turning every silent failure
into a panic (`native-ufs-panic`). That leaves two possibilities, both testable with the images this
project now carries:

1. **The platform timer does not advance with `cpus=1`.** `pollUfsTransfer()` bounds itself with
   `mach_absolute_time() >= deadline`; a frozen timer makes that loop infinite. Two independent
   observations already point that way: `IOSleep(2000)` never returned, and a 15 s watchdog thread
   never fired. `native-ufs-timer` measures the timebase directly, and `native-ufs-pollcap` replaces
   the deadline with an iteration bound (now the default, 1 000 000 polls).
2. **Repeated reads of `UTRLDBR` stall**, while a single read is fine (the ring2 result). The
   `native-ufs-ring=6` probe avoids all MMIO after the doorbell write: it places a NOP descriptor in
   the bootloader's list with `OCS = 0x0f` as a sentinel, rings once, then watches the sentinel in
   **memory** only.

State at hand-over, from the bootloader (all of it read before any write of ours): `cap=d5c7031f`
(`Nutrs=16`, `Nutmrs=8`, `AutoHs=1`, `As64=1`), `hcs=0000010f`, `hce=00000001`, `is=00000000`,
`ie=00000000`, `utrlba=0xc22f1000`, `utrlrsr=00000001`. SMMU stream `0x60` is bypassed
(`s2cr=1`, `cb1 sctlr=0`, `cbar=00010000`). The UIC channel answers
(`DME_GET PA_PWRMODE` → value 2, `DME_SET` → result 2 = INVALID_MIB_VALUE).

'''
t = t[:old_start] + new_section + t[old_end:]
p.write_text(t, encoding='utf-8')
print('ISSUE-UPSTREAM.md section 2 rewritten with the 2026-12-12 device results')
PY
head -20 "$W/ISSUE-UPSTREAM.md"
echo "ISSUE_UPDATE_DONE"
