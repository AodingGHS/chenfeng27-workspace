import pathlib
p = pathlib.Path('/mnt/e/新建文件夹 (2)/build-logs/p0-6a/page_host_test.c')
t = p.read_text()
# record the simulated return time after every page call
t = t.replace('''  UniXNUUiShowDiagPage(&ui, (CONST CHAR16 (*)[UNIXNU_DIAG_LINE_MAX])lines, 20, 15);''',
              '''  UniXNUUiShowDiagPage(&ui, (CONST CHAR16 (*)[UNIXNU_DIAG_LINE_MAX])lines, 20, 15);
  gW.page_return_ms = gW.now_ms;''')
t = t.replace('''  UniXNUUiShowDiagPage(&ui, (CONST CHAR16 (*)[UNIXNU_DIAG_LINE_MAX])lines, 20, 10);''',
              '''  UniXNUUiShowDiagPage(&ui, (CONST CHAR16 (*)[UNIXNU_DIAG_LINE_MAX])lines, 20, 10);
  gW.page_return_ms = gW.now_ms;''')
t = t.replace('''  UniXNUUiShowDiagPage(&ui, (CONST CHAR16 (*)[UNIXNU_DIAG_LINE_MAX])lines, 20, 30);''',
              '''  UniXNUUiShowDiagPage(&ui, (CONST CHAR16 (*)[UNIXNU_DIAG_LINE_MAX])lines, 20, 30);
  gW.page_return_ms = gW.now_ms;''')
t = t.replace('''  UniXNUUiShowDiagPage(&ui, (CONST CHAR16 (*)[UNIXNU_DIAG_LINE_MAX])lines, 20, 120);''',
              '''  UniXNUUiShowDiagPage(&ui, (CONST CHAR16 (*)[UNIXNU_DIAG_LINE_MAX])lines, 20, 120);
  gW.page_return_ms = gW.now_ms;''')
# geometry loop call
t = t.replace('''    UniXNUUiShowDiagPage(&ui, (CONST CHAR16 (*)[UNIXNU_DIAG_LINE_MAX])lines, n, 10);''',
              '''    UniXNUUiShowDiagPage(&ui, (CONST CHAR16 (*)[UNIXNU_DIAG_LINE_MAX])lines, n, 10);
    gW.page_return_ms = gW.now_ms;''')
p.write_text(t)
print('page_return_ms recorded at all call sites')
