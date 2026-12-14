import pathlib
p = pathlib.Path('/mnt/e/新建文件夹 (2)/build-logs/p0-4/integrate.py')
t = p.read_text()
old = "(O / 'Diag.c').replace(S / 'package/UniXNUPkg/Library/UniXNULib/DiagFormat.c')"
new = "(S / 'package/UniXNUPkg/Library/UniXNULib/DiagFormat.c').write_text((O / 'Diag.c').read_text())"
if old in t:
    t = t.replace(old, new)
    p.write_text(t)
    print('integrate.py fixed')
else:
    print('marker not found; nothing changed')
