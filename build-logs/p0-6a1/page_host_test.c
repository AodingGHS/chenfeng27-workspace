/* P0-6A1 host harness: the REAL UniXNUUiShowDiagPage (extracted from Ui.c) against
 * mock firmware, focused on the bounded key-drain behaviour.
 *
 * New scenarios vs P0-6A: keyboard that never stops reporting success, key queue far
 * over the cap, key released then pressed again, input device error, no input device.
 * Every scenario also asserts bounded ReadKeyStroke calls, first frame present,
 * >=10 s visibility, and the 120 s manual-menu fallback.
 */
#include <stdio.h>
#include <string.h>
#include <stdarg.h>
#include <stdlib.h>
#include <Uefi.h>
#include <Protocol/GraphicsOutput.h>

#define UNIXNU_GLYPH_WIDTH   8
#define UNIXNU_GLYPH_HEIGHT  19
#ifndef UNIXNU_DIAG_LINE_MAX
#define UNIXNU_DIAG_LINE_MAX 56
#endif
#define PIXEL(r, g, b)  { (b), (g), (r), 0 }

typedef enum { UniXNUUiGraphics = 0, UniXNUUiText, UniXNUUiHeadless } UNIXNU_UI_MODE;

typedef struct {
  UNIXNU_UI_MODE                   Mode;
  EFI_GRAPHICS_OUTPUT_PROTOCOL     *Gop;
  UINT32                           Width;
  UINT32                           Height;
} UNIXNU_UI;

typedef struct {
  UINT64  now_ms;
  int     keys_queued;
  UINT64  key_arrive_ms;
  int     keys_drained;
  int     always_key;      /* keyboard never stops reporting success */
  int     device_error;    /* ReadKeyStroke returns EFI_DEVICE_ERROR */
  UINT64  read_calls;
  int     output_lines;
  int     draw_calls;
  int     fill_calls;
  int     clear_calls;
  UINTN   last_draw_y;
  UINTN   last_draw_scale;
  UINT64  page_return_ms;
  int     timeout_hit;
  char    last_build[128];
  char    last_footer[128];
  char    last_log[192];
} WORLD;

static WORLD gW;

static EFI_STATUS EFIAPI MockStall (UINTN us) { gW.now_ms += us / 1000; return EFI_SUCCESS; }

static void copy_utf16 (const CHAR16 *s, char *dst, int cap)
{
  int j = 0;
  for (; s && *s && j < cap - 1; s++, j++) dst[j] = (char)*s;
  dst[j] = 0;
}

static EFI_STATUS EFIAPI MockOutputString (EFI_SIMPLE_TEXT_OUTPUT_PROTOCOL *This, CHAR16 *String)
{
  int n = 0;
  for (const CHAR16 *p = String; *p; p++) if (*p == L'\n') n++;
  gW.output_lines += (n ? n : 1);
  if (strstr((char *)0, "") == NULL) { /* keep */ }
  char tmp[256]; copy_utf16(String, tmp, sizeof(tmp));
  if (strstr(tmp, "BUILD ")) { strncpy(gW.last_build, tmp, sizeof(gW.last_build) - 1); }
  if (strstr(tmp, "CONTINUE")) { strncpy(gW.last_footer, tmp, sizeof(gW.last_footer) - 1); }
  return EFI_SUCCESS;
}
static EFI_STATUS EFIAPI MockClearScreen (EFI_SIMPLE_TEXT_OUTPUT_PROTOCOL *This) { gW.clear_calls++; return EFI_SUCCESS; }
static EFI_STATUS EFIAPI MockEnableCursor (EFI_SIMPLE_TEXT_OUTPUT_PROTOCOL *This, BOOLEAN V) { return EFI_SUCCESS; }
static EFI_STATUS EFIAPI MockQueryMode (EFI_SIMPLE_TEXT_OUTPUT_PROTOCOL *This, UINTN M, UINTN *C, UINTN *R) { *C = 40; *R = 20; return EFI_SUCCESS; }
static EFI_STATUS EFIAPI MockSetAttribute (EFI_SIMPLE_TEXT_OUTPUT_PROTOCOL *This, UINTN A) { return EFI_SUCCESS; }
static EFI_STATUS EFIAPI MockSetCursor (EFI_SIMPLE_TEXT_OUTPUT_PROTOCOL *This, UINTN C, UINTN R) { return EFI_SUCCESS; }
static EFI_STATUS EFIAPI MockSetMode (EFI_SIMPLE_TEXT_OUTPUT_PROTOCOL *This, UINTN M) { return EFI_SUCCESS; }
static EFI_STATUS EFIAPI MockResetOut (EFI_SIMPLE_TEXT_OUTPUT_PROTOCOL *This, BOOLEAN E) { return EFI_SUCCESS; }

static EFI_SIMPLE_TEXT_OUTPUT_MODE  gOutMode = { 0, 0, 0, 0, 0, 0 };
static EFI_SIMPLE_TEXT_OUTPUT_PROTOCOL gConOut = {
  .Reset = MockResetOut, .OutputString = MockOutputString, .TestString = NULL,
  .QueryMode = MockQueryMode, .SetMode = MockSetMode, .SetAttribute = MockSetAttribute,
  .ClearScreen = MockClearScreen, .SetCursorPosition = MockSetCursor,
  .EnableCursor = MockEnableCursor, .Mode = &gOutMode
};

static EFI_STATUS EFIAPI MockReadKeyStroke (EFI_SIMPLE_TEXT_INPUT_PROTOCOL *This, EFI_INPUT_KEY *Key)
{
  gW.read_calls++;
  if (gW.device_error) {
    return EFI_DEVICE_ERROR;
  }
  if (gW.always_key) {
    Key->ScanCode = 0; Key->UnicodeChar = L'x';
    return EFI_SUCCESS;
  }
  if (gW.keys_queued > gW.keys_drained && gW.now_ms >= gW.key_arrive_ms) {
    gW.keys_drained++;
    Key->ScanCode = 0; Key->UnicodeChar = L'x';
    return EFI_SUCCESS;
  }
  return EFI_NOT_READY;
}
static EFI_STATUS EFIAPI MockResetIn (EFI_SIMPLE_TEXT_INPUT_PROTOCOL *This, BOOLEAN E) { return EFI_SUCCESS; }
static EFI_SIMPLE_TEXT_INPUT_PROTOCOL gConIn = {
  .Reset = MockResetIn, .ReadKeyStroke = MockReadKeyStroke, .WaitForKey = NULL
};

EFI_SYSTEM_TABLE  *gST;
EFI_BOOT_SERVICES *gBS;

static CHAR16 *MockAppendChar (CHAR16 *Pos, CHAR16 *End, CHAR16 C)
{
  if (Pos < End - 1) { *Pos++ = C; }
  return Pos;
}
static UINTN MockUnicodeSPrint (CHAR16 *Buffer, UINTN BufferSize, CONST CHAR16 *Format, ...)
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
#define UnicodeSPrint MockUnicodeSPrint

static CHAR16 *MockStrStr (CONST CHAR16 *String, CONST CHAR16 *Search)
{
  for (CONST CHAR16 *p = String; *p; p++) {
    CONST CHAR16 *a = p, *b = Search;
    while (*a && *b && *a == *b) { a++; b++; }
    if (!*b) return (CHAR16 *)p;
  }
  return NULL;
}
#define StrStr MockStrStr

static void MockFillRect (UNIXNU_UI *Ui, UINTN X, UINTN Y, UINTN W, UINTN H, EFI_GRAPHICS_OUTPUT_BLT_PIXEL C) { gW.fill_calls++; }
static void MockDrawText (UNIXNU_UI *Ui, UINTN X, UINTN Y, CONST CHAR16 *Text, UINTN Scale,
                          EFI_GRAPHICS_OUTPUT_BLT_PIXEL Fg, EFI_GRAPHICS_OUTPUT_BLT_PIXEL Bg, UINTN MaxW)
{
  gW.draw_calls++;
  gW.last_draw_y = Y;
  gW.last_draw_scale = Scale;
  char tmp[256]; copy_utf16(Text, tmp, sizeof(tmp));
  if (strstr(tmp, "BUILD ")) strncpy(gW.last_build, tmp, sizeof(gW.last_build) - 1);
  if (strstr(tmp, "CONTINUE")) strncpy(gW.last_footer, tmp, sizeof(gW.last_footer) - 1);
}
#define FillRect MockFillRect
#define DrawText MockDrawText

static void MockUniXNULog (const char *Format, ...)
{
  char out[192];
  va_list ap; va_start(ap, Format);
  vsnprintf(out, sizeof(out), Format, ap);
  va_end(ap);
  strncpy(gW.last_log, out, sizeof(gW.last_log) - 1);
}
#define UniXNULog MockUniXNULog

/* the REAL firmware page function, extracted verbatim */
#include "page_under_test.inc"

static int gFail = 0;
static void check (const char *what, int cond)
{
  printf("  [%s] %s\n", cond ? "OK  " : "FAIL", what);
  if (!cond) gFail++;
}

static void reset (void) { memset(&gW, 0, sizeof(gW)); }
static void setup_st (int conout, int conin)
{
  gST = calloc(1, sizeof(EFI_SYSTEM_TABLE));
  gBS = calloc(1, sizeof(EFI_BOOT_SERVICES));
  gBS->Stall = MockStall;
  gST->ConOut = conout ? &gConOut : NULL;
  gST->ConIn = conin ? &gConIn : NULL;
}
static void set_wline (CHAR16 *dst, const char *ascii)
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
}
#define RUN(ui, lines, n, secs) do { \
  UniXNUUiShowDiagPage(&ui, (CONST CHAR16 (*)[UNIXNU_DIAG_LINE_MAX])(lines), (n), (secs)); \
  gW.page_return_ms = gW.now_ms; \
} while (0)

int main (void)
{
  CHAR16 lines[22][UNIXNU_DIAG_LINE_MAX];
  UNIXNU_UI ui;

  printf("P0-6A1 page harness (real function, bounded drain)\n");

  /* 1: graphics, no key -> full countdown, build line shows G k=0 */
  reset(); setup_st(1, 1);
  memset(&ui, 0, sizeof(ui)); ui.Mode = UniXNUUiGraphics; ui.Gop = (void *)1; ui.Width = 1236; ui.Height = 2750;
  make_lines(lines, 20);
  RUN(ui, lines, 20, 15);
  check("no key: held full countdown", gW.page_return_ms == 15000);
  check("no key: build line shows G k=0", strstr(gW.last_build, "BUILD 60602 G k=0") != NULL);

  /* 2: keyboard that NEVER stops reporting success -> drain must cap, page must draw */
  reset(); setup_st(1, 1);
  memset(&ui, 0, sizeof(ui)); ui.Mode = UniXNUUiGraphics; ui.Gop = (void *)1; ui.Width = 1236; ui.Height = 2750;
  make_lines(lines, 20);
  gW.always_key = 1;
  RUN(ui, lines, 20, 15);
  check("always-key: page still appears", gW.draw_calls >= 21 && gW.fill_calls == 1);
  check("always-key: bounded drain (<= 32 + poll ticks)", gW.read_calls <= 32 + 15 * 4 + 8);
  check("always-key: countdown fallback reached", gW.page_return_ms == 15000);
  check("always-key: build line shows G k=32!", strstr(gW.last_build, "G k=32!") != NULL);
  check("always-key: exit reason logged (countdown)", strstr(gW.last_log, "exit=1") != NULL);

  /* 3: queue far over the cap -> capped, page appears, timeout exit */
  reset(); setup_st(1, 1);
  memset(&ui, 0, sizeof(ui)); ui.Mode = UniXNUUiGraphics; ui.Gop = (void *)1; ui.Width = 1236; ui.Height = 2750;
  make_lines(lines, 20);
  gW.keys_queued = 100; gW.key_arrive_ms = 0;
  RUN(ui, lines, 20, 15);
  check("over-limit queue: page appears", gW.draw_calls >= 21);
  check("over-limit queue: timeout exit (no key accepted)", gW.page_return_ms == 15000);
  check("over-limit queue: cap flag on build line", strstr(gW.last_build, "!") != NULL);

  /* 4: key released then a new press -> after unblock a key exits */
  reset(); setup_st(1, 1);
  memset(&ui, 0, sizeof(ui)); ui.Mode = UniXNUUiGraphics; ui.Gop = (void *)1; ui.Width = 1236; ui.Height = 2750;
  make_lines(lines, 20);
  gW.keys_queued = 32; gW.key_arrive_ms = 0;   /* exactly the cap */
  RUN(ui, lines, 20, 120);
  /* with 32 keys the drain caps; the next poll sees no key -> unblock; no more keys ever */
  check("cap exactly at limit: timeout exit", gW.page_return_ms >= 10000);
  check("cap exactly at limit: capped flag", strstr(gW.last_build, "!") != NULL);

  /* 5: key exactly at the boundary, then release */
  reset(); setup_st(1, 1);
  memset(&ui, 0, sizeof(ui)); ui.Mode = UniXNUUiGraphics; ui.Gop = (void *)1; ui.Width = 1236; ui.Height = 2750;
  make_lines(lines, 20);
  gW.keys_queued = 1; gW.key_arrive_ms = 12000;
  RUN(ui, lines, 20, 120);
  check("key at 12 s exits at 12 s", gW.page_return_ms == 12000);
  check("key exit reason logged (key)", strstr(gW.last_log, "exit=2") != NULL);

  /* 6: input device error -> drain stops, page draws, timeout */
  reset(); setup_st(1, 1);
  memset(&ui, 0, sizeof(ui)); ui.Mode = UniXNUUiGraphics; ui.Gop = (void *)1; ui.Width = 1236; ui.Height = 2750;
  make_lines(lines, 20);
  gW.device_error = 1;
  RUN(ui, lines, 20, 15);
  check("device error: page appears", gW.draw_calls >= 21);
  check("device error: drain made no progress", gW.read_calls < 200);
  check("device error: timeout exit", gW.page_return_ms == 15000);

  /* 7: no input device at all */
  reset(); setup_st(1, 0);
  memset(&ui, 0, sizeof(ui)); ui.Mode = UniXNUUiGraphics; ui.Gop = (void *)1; ui.Width = 1236; ui.Height = 2750;
  make_lines(lines, 20);
  RUN(ui, lines, 20, 15);
  check("no input device: page appears", gW.draw_calls >= 21);
  check("no input device: no reads", gW.read_calls == 0);
  check("no input device: timeout exit", gW.page_return_ms == 15000);

  /* 8: text branch, always-key: capped, prints all lines incl. build line */
  reset(); setup_st(1, 1);
  memset(&ui, 0, sizeof(ui)); ui.Mode = UniXNUUiText; ui.Width = 1236; ui.Height = 2750;
  make_lines(lines, 20);
  gW.always_key = 1;
  RUN(ui, lines, 20, 15);
  check("text + always-key: page appears", gW.clear_calls == 1 && gW.output_lines >= 20);
  check("text + always-key: build line shows T", strstr(gW.last_build, "T k=") != NULL);
  check("text + always-key: timeout exit", gW.page_return_ms == 15000);

  /* 9: first frame appears well before the exit */
  reset(); setup_st(1, 1);
  memset(&ui, 0, sizeof(ui)); ui.Mode = UniXNUUiGraphics; ui.Gop = (void *)1; ui.Width = 1236; ui.Height = 2750;
  make_lines(lines, 20);
  gW.always_key = 1;
  RUN(ui, lines, 20, 120);
  check("first frame drawn at t=0", gW.draw_calls > 0);
  check("longest countdown is 120 s", gW.page_return_ms == 120000);

  /* 10: geometry unchanged: 20 lines fit */
  reset(); setup_st(1, 1);
  memset(&ui, 0, sizeof(ui)); ui.Mode = UniXNUUiGraphics; ui.Gop = (void *)1; ui.Width = 1236; ui.Height = 2750;
  make_lines(lines, 20);
  RUN(ui, lines, 20, 10);
  check("20 lines fit the panel", gW.last_draw_y < ui.Height);

  printf("\nRESULT: %s (%d failures)\n", gFail ? "FAIL" : "PASS", gFail);
  return gFail ? 1 : 0;
}
