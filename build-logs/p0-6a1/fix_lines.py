import pathlib
p = pathlib.Path('/mnt/e/新建文件夹 (2)/build-logs/p0-6a1/page_host_test.c')
t = p.read_text()
old = '''static UINTN make_lines (CHAR16 lines[][UNIXNU_DIAG_LINE_MAX], int n)
{
  for (int i = 0; i < n; i++) {
    if (i == 1) { strcpy((char *)lines[i], "BUILD 60602"); }
    else { snprintf((char *)lines[i], UNIXNU_DIAG_LINE_MAX, "LINE %02d OK", i); }
    lines[i][strlen((char *)lines[i])] = 0;
  }
  return n;
}'''
new = '''static void set_wline (CHAR16 *dst, const char *ascii)
{
  while (*ascii) { *dst++ = (CHAR16)(unsigned char)*ascii++; }
  *dst = 0;
}
static UINTN make_lines (CHAR16 lines[][UNIXNU_DIAG_LINE_MAX], int n)
{
  char tmp[UNIXNU_DIAG_LINE_MAX];
  for (int i = 0; i < n; i++) {
    if (i == 1) { set_wline(lines[i], "BUILD 60602"); }
    else { snprintf(tmp, sizeof(tmp), "LINE %02d OK", i); set_wline(lines[i], tmp); }
  }
  return n;
}'''
assert old in t
t = t.replace(old, new)
p.write_text(t)
print('make_lines fixed to wide chars')
