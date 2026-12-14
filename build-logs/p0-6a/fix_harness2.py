import pathlib
p = pathlib.Path('/mnt/e/新建文件夹 (2)/build-logs/p0-6a/page_host_test.c')
t = p.read_text()
t = t.replace('#include <stdarg.h>', '#include <stdarg.h>\n#include <stdlib.h>')
t = t.replace('geometry %d lines: scale=%zu last_y=%zu < height',
              'geometry %d lines: scale=%llu last_y=%llu < height')
p.write_text(t)
print('fixed includes + format')
