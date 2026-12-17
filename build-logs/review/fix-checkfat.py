import pathlib
p = pathlib.Path('/mnt/e/新建文件夹 (2)/build-logs/review/check-fat.py')
t = p.read_text()
t = t.replace("read(64)", "read(512)")
p.write_text(t)
print('fixed read size:', 'read(512)' in t)
