import pathlib
p = pathlib.Path('/mnt/e/新建文件夹 (2)/build-logs/p0-6a/test_format2.c')
t = p.read_text()
t = t.replace('#include "UniXNUDiag.h"', '#include <Protocol/UniXNUDiag.h>')
p.write_text(t)
print('include fixed:', '#include <Protocol/UniXNUDiag.h>' in t)
