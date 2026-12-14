import pathlib
p = pathlib.Path('/mnt/e/新建文件夹 (2)/build-logs/p0-6a1/page_host_test.c')
t = p.read_text()
# add a UniXNULog mock + a last_log field
t = t.replace('''  char    last_build[128];
  char    last_footer[128];''', '''  char    last_build[128];
  char    last_footer[128];
  char    last_log[192];''')
t = t.replace('''#define FillRect MockFillRect
#define DrawText MockDrawText''', '''#define FillRect MockFillRect
#define DrawText MockDrawText

static void MockUniXNULog (const char *Format, ...)
{
  char out[192];
  va_list ap; va_start(ap, Format);
  vsnprintf(out, sizeof(out), Format, ap);
  va_end(ap);
  strncpy(gW.last_log, out, sizeof(gW.last_log) - 1);
}
#define UniXNULog MockUniXNULog''')
# assert the exit reason is logged in two scenarios
t = t.replace('''  check("always-key: build line shows G k=32!", strstr(gW.last_build, "G k=32!") != NULL);''',
              '''  check("always-key: build line shows G k=32!", strstr(gW.last_build, "G k=32!") != NULL);
  check("always-key: exit reason logged (countdown)", strstr(gW.last_log, "exit=1") != NULL);''')
t = t.replace('''  check("key at 12 s exits at 12 s", gW.page_return_ms == 12000);''',
              '''  check("key at 12 s exits at 12 s", gW.page_return_ms == 12000);
  check("key exit reason logged (key)", strstr(gW.last_log, "exit=2") != NULL);''')
p.write_text(t)
print('harness: UniXNULog mock + exit-reason assertions added')
