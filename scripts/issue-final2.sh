#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/issue-final2.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
python3 - <<'PY'
import pathlib
w = pathlib.Path('/mnt/e/新建文件夹 (2)')
p = w / 'ISSUE-UPSTREAM.md'
t = p.read_text(encoding='utf-8')
start = t.find('## 2. Doorbell writes return')
end = t.find('## 3. Register map used')
assert start > 0 and end > start
new = '''## 2. Stopping the request list breaks this controller (root cause, 2026-12-12)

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

'''
t = t[:start] + new + t[end:]
p.write_text(t, encoding='utf-8')
print('ISSUE-UPSTREAM.md: section 2 rewritten with the root cause')
PY
grep -n 'Stopping the request list' "$W/ISSUE-UPSTREAM.md" | head -2
echo "ISSUE_FINAL2_DONE"
