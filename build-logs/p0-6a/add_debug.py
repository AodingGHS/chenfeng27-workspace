import pathlib
p = pathlib.Path('/mnt/e/新建文件夹 (2)/build-logs/p0-6a/page_host_test.c')
t = p.read_text()
# add debug prints right after each page call's time recording
t = t.replace('  gW.page_return_ms = gW.now_ms;',
              '  gW.page_return_ms = gW.now_ms;\n  printf("      [debug] returned at %llu ms, output=%d draw=%d\\n", (unsigned long long)gW.page_return_ms, gW.output_lines, gW.draw_calls);')
p.write_text(t)
print('debug prints added')
