#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/linkstart2-patch.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
F="$HOME/chenfeng-local/drivers/NativeUfs/NativeUfs.cpp"
python3 - "$F" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
if 'linkstart == 1' in t:
    print('already patched')
    raise SystemExit(0)
old = '''      const uint32_t hcs = read32 (gHost.hc, 0x30);
      panic ("NATIVE_UFS linkstart: code=%x is=%08x ulss=%u loops=%u\\n"'''
new = '''      const uint32_t hcs = read32 (gHost.hc, 0x30);
      if (linkstart == 1) panic ("NATIVE_UFS linkstart: code=%x is=%08x ulss=%u loops=%u\\n"'''
assert old in t
t = t.replace(old, new, 1)
t = t.replace('''             read32 (gHost.hc, 0x40), read32 (gHost.hc, 0x44));
    }
  }''', '''             read32 (gHost.hc, 0x40), read32 (gHost.hc, 0x44));
      // linkstart == 2: keep going with the trained link, no panic.
      gRootDiagnostic.stage = "link startup";
    }
  }''', 1)
p.write_text(t)
print('linkstart=2 (continue after startup) added')
PY
grep -n 'linkstart == 1' "$F" | head -2
echo "LINKSTART2_PATCH_DONE"
