import pathlib
p = pathlib.Path('/mnt/e/新建文件夹 (2)/build-logs/p0-6a1/page_host_test.c')
t = p.read_text()
old = '''static UINTN MockUniCodeSPrint (CHAR16 *Buffer, UINTN BufferSize, CONST CHAR16 *Format, ...)'''
# replace the whole naive implementation with a mini EDK-II formatter that understands %s as CHAR16*
start = t.find(old)
assert start != -1
end = t.find('#define UniCodeSPrint MockUniCodeSPrint')
if end < 0:
    end = t.find('#define UnicodeSPrint MockUniCodeSPrint')
assert end != -1
end = t.find('\n', end) + 1
new = r'''static CHAR16 *MockAppendChar (CHAR16 *Pos, CHAR16 *End, CHAR16 C)
{
  if (Pos < End - 1) { *Pos++ = C; }
  return Pos;
}
static UINTN MockUniCodeSPrint (CHAR16 *Buffer, UINTN BufferSize, CONST CHAR16 *Format, ...)
{
  CHAR16  *End = Buffer + BufferSize / sizeof (CHAR16);
  CHAR16  *Pos = Buffer;
  va_list  ap;
  va_start(ap, Format);
  for (CONST CHAR16 *p = Format; *p && Pos < End - 1; p++) {
    if (*p != L'%') { Pos = MockAppendChar(Pos, End, *p); continue; }
    p++;
    switch (*p) {
      case L's': {
        CONST CHAR16 *s = va_arg(ap, CONST CHAR16 *);
        while (s && *s && Pos < End - 1) Pos = MockAppendChar(Pos, End, *s++);
        break;
      }
      case L'c': {
        int c = va_arg(ap, int);
        Pos = MockAppendChar(Pos, End, (CHAR16)c);
        break;
      }
      case L'u': case L'd': {
        unsigned v = va_arg(ap, unsigned);
        CHAR16 b[24]; int n = 0;
        if (v == 0) b[n++] = L'0';
        while (v) { b[n++] = (CHAR16)(L'0' + v % 10); v /= 10; }
        while (n > 0) Pos = MockAppendChar(Pos, End, b[--n]);
        break;
      }
      case L'x': case L'X': {
        unsigned v = va_arg(ap, unsigned);
        const CHAR16 *hex = L"0123456789abcdef";
        CHAR16 b[24]; int n = 0;
        if (v == 0) b[n++] = L'0';
        while (v) { b[n++] = hex[v & 0xF]; v >>= 4; }
        while (n > 0) Pos = MockAppendChar(Pos, End, b[--n]);
        break;
      }
      case L'%': Pos = MockAppendChar(Pos, End, L'%'); break;
      default: Pos = MockAppendChar(Pos, End, L'?'); break;
    }
  }
  va_end(ap);
  if (Pos < End) { *Pos = 0; } else { Buffer[End - Buffer - 1] = 0; }
  return (UINTN)(Pos - Buffer);
}
#define UnicodeSPrint MockUniCodeSPrint
'''
t = t[:start] + new + t[end:]
p.write_text(t)
print('mini formatter installed')
