import pathlib
p = pathlib.Path('/mnt/e/新建文件夹 (2)/build-logs/p0-6a/page_host_test.c')
t = p.read_text()
# align the harness expectations with the exact hold (250 ms tick granularity)
t = t.replace('check("text branch ignored key before 10 s", gW.page_return_ms >= 15000);',
              'check("text branch ignored key before 10 s", gW.page_return_ms == 15000);')
t = t.replace('check("graphics returned after 10 s timeout", gW.page_return_ms >= 10000 && gW.page_return_ms <= 10500);',
              'check("graphics returned after 10 s timeout", gW.page_return_ms == 10000);')
t = t.replace('check("key at 1 s ignored, page held to 30 s", gW.page_return_ms >= 29999);',
              'check("key at 1 s ignored, page held to 30 s", gW.page_return_ms == 30000);')
t = t.replace('check("page returns control (menu takeover possible)", gW.page_return_ms >= 10000);',
              'check("page returns control (menu takeover possible)", gW.page_return_ms == 10000);')
t = t.replace('check("no key: page held for the whole countdown", gW.page_return_ms >= 15000);',
              'check("no key: page held for the whole countdown", gW.page_return_ms == 15000);')
p.write_text(t)
print('harness expectations aligned')
