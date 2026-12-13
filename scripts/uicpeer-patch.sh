#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/uicpeer-patch.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
F="$HOME/chenfeng-local/drivers/NativeUfs/NativeUfs.cpp"
cp -f "$F" "$W/build-logs/NativeUfs.cpp.before-uicpeer"
python3 - "$F" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
if 'uic == 3' in t:
    print('already patched')
    raise SystemExit(0)
old = '''      const uint32_t setCode = hostDme (0x02, 0x1560, 0, uic == 1 ? 0x11U : 0x10U, &value);'''
new = '''      if (uic == 3) {
        // Ask the device's own UniPro layer: a peer answer proves the link and the device are alive
        // without submitting any UTP command.
        uint32_t v = 0;
        const uint32_t peerGear = hostDme (0x03, 0x1563, 0, 0, &v);   // DME_PEER_GET PA_TXGEAR
        const uint32_t peerGearValue = v;
        const uint32_t peerPwr = hostDme (0x03, 0x1560, 0, 0, &v);    // DME_PEER_GET PA_PWRMODE
        const uint32_t peerPwrValue = v;
        const uint32_t peerLanes = hostDme (0x03, 0x1568, 0, 0, &v);  // DME_PEER_GET (lane enable area)
        const uint32_t peerLanesValue = v;
        panic ("NATIVE_UFS uic peer:\\n"
               "txgear %x/%x pwr %x/%x lanes %x/%x\\n"
               "hcs=%08x is=%08x",
               peerGear, peerGearValue, peerPwr, peerPwrValue, peerLanes, peerLanesValue,
               read32 (gHost.hc, 0x30), read32 (gHost.hc, 0x20));
      }
      const uint32_t setCode = hostDme (0x02, 0x1560, 0, uic == 1 ? 0x11U : 0x10U, &value);'''
assert old in t, 'anchor'
p.write_text(t.replace(old, new, 1))
print('uic=3 (DME_PEER_GET) added')
PY
grep -n 'uic == 3' "$F" | head -2
echo "UICP EER_PATCH_DONE"
