#!/usr/bin/env bash
# add UniXNUPkg.dec to the driver INF [Packages] so the diag GUID resolves
export LANG=C.UTF-8
S=/home/sx/chenfeng-local/p04diag
python3 - "$S/package/UniXNUPkg/Driver/UniXNURamDiskDxe/UniXNURamDiskDxe.inf" <<'PY'
import sys
p = sys.argv[1]
t = open(p).read()
print('--- before ---')
print(t)
if 'UniXNUPkg/UniXNUPkg.dec' not in t:
    if '[Packages]' in t:
        # insert after the [Packages] header line(s)
        lines = t.splitlines()
        out = []
        inserted = False
        for line in lines:
            out.append(line)
            if not inserted and line.strip() == '[Packages]':
                # keep existing entries then add ours at the end of the section
                pass
        # simpler: append the package right after the header
        t2 = t.replace('[Packages]', '[Packages]\n  UniXNUPkg/UniXNUPkg.dec', 1)
        open(p, 'w').write(t2)
        print('--- after ---')
        print(t2)
    else:
        t2 = t.rstrip() + '\n\n[Packages]\n  UniXNUPkg/UniXNUPkg.dec\n'
        open(p, 'w').write(t2)
        print('--- after ---')
        print(t2)
else:
    print('already has UniXNUPkg.dec')
PY
