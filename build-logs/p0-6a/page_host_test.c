/* P0-6A host harness: compile the REAL UniXNUUiShowDiagPage (extracted from Ui.c)
 * against mock GOP / ConOut / ConIn / clock, and assert the branch + key policy.
 *
 * Scenarios: text branch, graphics branch, headless, no key, residual key before
 * the 10 s hold, key after the hold, 20/21/22 line geometry, menu takeover.
 */
#include <stdio.h>
#include <string.h>
#include <stdarg.h>
#include <stdlib.h>
#include <Uefi.h>
#include <Protocol/GraphicsOutput.h>

/* ---- constants normally provided by the firmware headers ---- */
#define UNIXNU_GLYPH_WIDTH   8
#define UNIXNU_GLYPH_HEIGHT  19
#ifndef UNIXNU_DIAG_LINE_MAX
#define UNIXNU_DIAG_LINE_MAX 56
#endif
#define PIXEL(r, g, b)  { (b), (g), (r), 0 }

typedef enum { UniXNUUiGraphics = 0, UniXNUUiText, UniXNUUiHeadless } UNIXNU_UI_MODE;

/* minimal UNIXNU_UI: only the fields the page function reads */
typedef struct {
  UNIXNU_UI_MODE                   Mode;
  EFI_GRAPHICS_OUTPUT_PROTOCOL     *Gop;
  UINT32                           Width;
  UINT32                           Height;
} UNIXNU_UI;

/* ---- simulated world ---- */
typedef struct {
  UINT64  now_ms;          /* simulated clock */
  int     keys_queued;     /* how many keys the mock keyboard can deliver */
  UINT64  key_arrive_ms;   /* when the key arrives */
  int     keys_drained;    /* keys consumed */
  int     output_lines;    /* ConOut OutputString calls */
  int     draw_calls;      /* DrawText calls */
  int     fill_calls;      /* FillRect calls */
  int     clear_calls;
  int     cursor_calls;
  UINTN   last_draw_y;
  UINTN   last_draw_scale;
  int     last_draw_count; /* how many lines were drawn before returning */
  UINT64  first_draw_ms;
  UINT64  page_return_ms;
  UINT32  last_remaining;
  char    last_footer[128];
} WORLD;

static WORLD gW;

static EFI_STATUS EFIAPI MockStall (UINTN us) { (void)0; gW.now_ms += us / 1000; return EFI_SUCCESS; }

/* ---- ConOut mock ---- */
static EFI_STATUS EFIAPI MockOutputString (EFI_SIMPLE_TEXT_OUTPUT_PROTOCOL *This, CHAR16 *String)
{
  int n = 0;
  for (const CHAR16 *p = String; *p; p++) if (*p == L'\n') n++;
  gW.output_lines += (n ? n : 1);
  /* remember the footer text (ASCII-ish) for assertions */
  int j = 0;
  for (const CHAR16 *p = String; *p && j < (int)sizeof(gW.last_footer) - 1; p++, j++)
    gW.last_footer[j] = (char)*p;
  gW.last_footer[j] = 0;
  return EFI_SUCCESS;
}
static EFI_STATUS EFIAPI MockClearScreen (EFI_SIMPLE_TEXT_OUTPUT_PROTOCOL *This) { gW.clear_calls++; return EFI_SUCCESS; }
static EFI_STATUS EFIAPI MockEnableCursor (EFI_SIMPLE_TEXT_OUTPUT_PROTOCOL *This, BOOLEAN Visible) { gW.cursor_calls++; return EFI_SUCCESS; }
static EFI_STATUS EFIAPI MockQueryMode (EFI_SIMPLE_TEXT_OUTPUT_PROTOCOL *This, UINTN Mode, UINTN *C, UINTN *R) { *C = 40; *R = 20; return EFI_SUCCESS; }
static EFI_STATUS EFIAPI MockSetAttribute (EFI_SIMPLE_TEXT_OUTPUT_PROTOCOL *This, UINTN A) { return EFI_SUCCESS; }
static EFI_STATUS EFIAPI MockSetCursor (EFI_SIMPLE_TEXT_OUTPUT_PROTOCOL *This, UINTN C, UINTN R) { return EFI_SUCCESS; }
static EFI_STATUS EFIAPI MockSetMode (EFI_SIMPLE_TEXT_OUTPUT_PROTOCOL *This, UINTN M) { return EFI_SUCCESS; }
static EFI_STATUS EFIAPI MockResetOut (EFI_SIMPLE_TEXT_OUTPUT_PROTOCOL *This, BOOLEAN E) { return EFI_SUCCESS; }

static EFI_SIMPLE_TEXT_OUTPUT_MODE  gOutMode = { 0, 0, 0, 0, 0, 0 };
static EFI_SIMPLE_TEXT_OUTPUT_PROTOCOL gConOut = {
  .Reset = MockResetOut,
  .OutputString = MockOutputString,
  .TestString = NULL,
  .QueryMode = MockQueryMode,
  .SetMode = MockSetMode,
  .SetAttribute = MockSetAttribute,
  .ClearScreen = MockClearScreen,
  .SetCursorPosition = MockSetCursor,
  .EnableCursor = MockEnableCursor,
  .Mode = &gOutMode
};

/* ---- ConIn mock ---- */
static EFI_STATUS EFIAPI MockReadKeyStroke (EFI_SIMPLE_TEXT_INPUT_PROTOCOL *This, EFI_INPUT_KEY *Key)
{
  if (gW.keys_queued > gW.keys_drained && gW.now_ms >= gW.key_arrive_ms) {
    gW.keys_drained++;
    Key->ScanCode = 0;
    Key->UnicodeChar = L'x';
    return EFI_SUCCESS;
  }
  return EFI_NOT_READY;
}
static EFI_STATUS EFIAPI MockResetIn (EFI_SIMPLE_TEXT_INPUT_PROTOCOL *This, BOOLEAN E) { return EFI_SUCCESS; }
static EFI_SIMPLE_TEXT_INPUT_PROTOCOL gConIn = {
  .Reset = MockResetIn,
  .ReadKeyStroke = MockReadKeyStroke,
  .WaitForKey = NULL
};

/* ---- global tables ---- */
EFI_SYSTEM_TABLE  *gST;
EFI_BOOT_SERVICES *gBS;

/* ---- firmware helpers the page function calls ---- */
static UINTN MockUnicodeSPrint (CHAR16 *Buffer, UINTN BufferSize, CONST CHAR16 *Format, ...)
{
  char fmt[128], out[256];
  int i = 0;
  for (const CHAR16 *p = Format; *p && i < 127; p++, i++) fmt[i] = (char)*p;
  fmt[i] = 0;
  va_list ap;
  va_start(ap, Format);
  vsnprintf(out, sizeof(out), fmt, ap);
  va_end(ap);
  UINTN n = 0;
  for (; out[n] && (n + 1) * sizeof(CHAR16) < BufferSize; n++) Buffer[n] = (CHAR16)(UINT8)out[n];
  Buffer[n] = 0;
  return n;
}
#define UnicodeSPrint MockUnicodeSPrint

static CHAR16 *MockStrStr (CONST CHAR16 *String, CONST CHAR16 *Search)
{
  for (CONST CHAR16 *p = String; *p; p++) {
    CONST CHAR16 *a = p; CONST CHAR16 *b = Search;
    while (*a && *b && *a == *b) { a++; b++; }
    if (!*b) return (CHAR16 *)p;
  }
  return NULL;
}
#define StrStr MockStrStr

/* mocks for the drawing primitives */
static void MockFillRect (UNIXNU_UI *Ui, UINTN X, UINTN Y, UINTN W, UINTN H, EFI_GRAPHICS_OUTPUT_BLT_PIXEL Color)
{
  gW.fill_calls++;
}
static void MockDrawText (UNIXNU_UI *Ui, UINTN X, UINTN Y, CONST CHAR16 *Text, UINTN Scale,
                          EFI_GRAPHICS_OUTPUT_BLT_PIXEL Fg, EFI_GRAPHICS_OUTPUT_BLT_PIXEL Bg, UINTN MaxW)
{
  if (gW.draw_calls == 0) gW.first_draw_ms = gW.now_ms;
  gW.draw_calls++;
  gW.last_draw_y = Y;
  gW.last_draw_scale = Scale;
  int j = 0;
  for (const CHAR16 *p = Text; *p && j < (int)sizeof(gW.last_footer) - 1; p++, j++) gW.last_footer[j] = (char)*p;
  gW.last_footer[j] = 0;
}
#define FillRect MockFillRect
#define DrawText MockDrawText

/* ---- the REAL firmware page function (extracted verbatim from Ui.c) ---- */
#include "page_under_test.inc"

/* ---- harness ---- */
static int gFail = 0;
static void check (const char *what, int cond)
{
  printf("  [%s] %s\n", cond ? "OK  " : "FAIL", what);
  if (!cond) gFail++;
}

static void reset (void)
{
  memset(&gW, 0, sizeof(gW));
  gW.key_arrive_ms = 0;
}

static void setup_st (int with_conout, int with_conin)
{
  gST = calloc(1, sizeof(EFI_SYSTEM_TABLE));
  gBS = calloc(1, sizeof(EFI_BOOT_SERVICES));
  gBS->Stall = MockStall;
  gST->ConOut = with_conout ? &gConOut : NULL;
  gST->ConIn = with_conin ? &gConIn : NULL;
}

static UINTN make_lines (CHAR16 lines[][UNIXNU_DIAG_LINE_MAX], int n, int long_line)
{
  for (int i = 0; i < n; i++) {
    if (long_line) {
      /* exactly LINE_MAX-1 printable chars: put the longest legal line in every slot */
      for (int j = 0; j < UNIXNU_DIAG_LINE_MAX - 1; j++) lines[i][j] = L'A' + (j % 26);
      lines[i][UNIXNU_DIAG_LINE_MAX - 1] = 0;
    } else {
      snprintf((char *)lines[i], UNIXNU_DIAG_LINE_MAX, "LINE %02d OK", i);
      lines[i][strlen((char *)lines[i])] = 0;
    }
  }
  return n;
}

int main (void)
{
  CHAR16 lines[22][UNIXNU_DIAG_LINE_MAX];
  UNIXNU_UI ui;
  memset(&ui, 0, sizeof(ui));
  ui.Width = 1236; ui.Height = 2750;

  printf("P0-6A page host harness (real function, mock firmware)\n");

  /* 1: text branch: ConOut present, Mode!=Graphics -> prints lines, forced hold */
  reset(); setup_st(1, 1);
  memset(&ui, 0, sizeof(ui)); ui.Mode = UniXNUUiText; ui.Width = 1236; ui.Height = 2750;
  make_lines(lines, 20, 0);
  gW.keys_queued = 1; gW.key_arrive_ms = 3000;   /* residual key during the forced hold */
  UniXNUUiShowDiagPage(&ui, (CONST CHAR16 (*)[UNIXNU_DIAG_LINE_MAX])lines, 20, 15);
  gW.page_return_ms = gW.now_ms;
  printf("      [debug] returned at %llu ms, output=%d draw=%d\n", (unsigned long long)gW.page_return_ms, gW.output_lines, gW.draw_calls);
  check("text branch entered", gW.clear_calls == 1 && gW.output_lines >= 20);
  check("text branch ignored key before 10 s", gW.page_return_ms == 15000);

  /* 2: graphics branch: draw calls for all lines + footer */
  reset(); setup_st(1, 1);
  memset(&ui, 0, sizeof(ui)); ui.Mode = UniXNUUiGraphics; ui.Gop = (void *)1; ui.Width = 1236; ui.Height = 2750;
  make_lines(lines, 20, 0);
  gW.keys_queued = 0;
  UniXNUUiShowDiagPage(&ui, (CONST CHAR16 (*)[UNIXNU_DIAG_LINE_MAX])lines, 20, 10);
  gW.page_return_ms = gW.now_ms;
  printf("      [debug] returned at %llu ms, output=%d draw=%d\n", (unsigned long long)gW.page_return_ms, gW.output_lines, gW.draw_calls);
  check("graphics branch drew all 20 lines + footer", gW.draw_calls >= 21);
  check("graphics branch filled background", gW.fill_calls == 1);
  check("graphics returned after 10 s timeout", gW.page_return_ms == 10000);

  /* 3: residual key before 10 s must NOT dismiss */
  reset(); setup_st(1, 1);
  memset(&ui, 0, sizeof(ui)); ui.Mode = UniXNUUiGraphics; ui.Gop = (void *)1; ui.Width = 1236; ui.Height = 2750;
  make_lines(lines, 20, 0);
  gW.keys_queued = 1; gW.key_arrive_ms = 1000;
  UniXNUUiShowDiagPage(&ui, (CONST CHAR16 (*)[UNIXNU_DIAG_LINE_MAX])lines, 20, 30);
  gW.page_return_ms = gW.now_ms;
  printf("      [debug] returned at %llu ms, output=%d draw=%d\n", (unsigned long long)gW.page_return_ms, gW.output_lines, gW.draw_calls);
  check("key at 1 s ignored, page held to 30 s", gW.page_return_ms == 30000);

  /* 4: key after the 10 s hold dismisses */
  reset(); setup_st(1, 1);
  memset(&ui, 0, sizeof(ui)); ui.Mode = UniXNUUiGraphics; ui.Gop = (void *)1; ui.Width = 1236; ui.Height = 2750;
  make_lines(lines, 20, 0);
  gW.keys_queued = 1; gW.key_arrive_ms = 12000;
  UniXNUUiShowDiagPage(&ui, (CONST CHAR16 (*)[UNIXNU_DIAG_LINE_MAX])lines, 20, 120);
  gW.page_return_ms = gW.now_ms;
  printf("      [debug] returned at %llu ms, output=%d draw=%d\n", (unsigned long long)gW.page_return_ms, gW.output_lines, gW.draw_calls);
  check("key at 12 s dismisses right after 12 s", gW.page_return_ms >= 12000 && gW.page_return_ms <= 13000);

  /* 5: headless: no ConOut, no Gop -> returns immediately, no crash */
  reset(); setup_st(0, 0);
  memset(&ui, 0, sizeof(ui)); ui.Mode = UniXNUUiHeadless; ui.Width = 0; ui.Height = 0;
  make_lines(lines, 20, 0);
  UniXNUUiShowDiagPage(&ui, (CONST CHAR16 (*)[UNIXNU_DIAG_LINE_MAX])lines, 20, 10);
  gW.page_return_ms = gW.now_ms;
  printf("      [debug] returned at %llu ms, output=%d draw=%d\n", (unsigned long long)gW.page_return_ms, gW.output_lines, gW.draw_calls);
  check("headless returns with no output", gW.output_lines == 0 && gW.draw_calls == 0);

  /* 6/7/8: geometry for 20/21/22 lines must fit (footer inside the panel) */
  for (int n = 20; n <= 22; n++) {
    reset(); setup_st(1, 1);
    memset(&ui, 0, sizeof(ui)); ui.Mode = UniXNUUiGraphics; ui.Gop = (void *)1; ui.Width = 1236; ui.Height = 2750;
    make_lines(lines, n, 1);   /* longest legal line */
    gW.keys_queued = 0;
    UniXNUUiShowDiagPage(&ui, (CONST CHAR16 (*)[UNIXNU_DIAG_LINE_MAX])lines, n, 10);
    gW.page_return_ms = gW.now_ms;
  printf("      [debug] returned at %llu ms, output=%d draw=%d\n", (unsigned long long)gW.page_return_ms, gW.output_lines, gW.draw_calls);
    char buf[96];
    snprintf(buf, sizeof(buf), "geometry %d lines: scale=%llu last_y=%llu < height", n, gW.last_draw_scale, gW.last_draw_y);
    check(buf, gW.last_draw_y < ui.Height && gW.draw_calls >= n + 1);
  }

  /* 9: menu takeover: the page returns then the caller would draw the menu */
  reset(); setup_st(1, 1);
  memset(&ui, 0, sizeof(ui)); ui.Mode = UniXNUUiText; ui.Width = 1236; ui.Height = 2750;
  make_lines(lines, 20, 0);
  gW.keys_queued = 0;
  UniXNUUiShowDiagPage(&ui, (CONST CHAR16 (*)[UNIXNU_DIAG_LINE_MAX])lines, 20, 10);
  gW.page_return_ms = gW.now_ms;
  printf("      [debug] returned at %llu ms, output=%d draw=%d\n", (unsigned long long)gW.page_return_ms, gW.output_lines, gW.draw_calls);
  gW.clear_calls = 0;  /* the menu clears and redraws after the page returns */
  check("page returns control (menu takeover possible)", gW.page_return_ms == 10000);

  /* 10: no key at all: full countdown */
  reset(); setup_st(1, 1);
  memset(&ui, 0, sizeof(ui)); ui.Mode = UniXNUUiGraphics; ui.Gop = (void *)1; ui.Width = 1236; ui.Height = 2750;
  make_lines(lines, 20, 0);
  gW.keys_queued = 0;
  UniXNUUiShowDiagPage(&ui, (CONST CHAR16 (*)[UNIXNU_DIAG_LINE_MAX])lines, 20, 15);
  gW.page_return_ms = gW.now_ms;
  printf("      [debug] returned at %llu ms, output=%d draw=%d\n", (unsigned long long)gW.page_return_ms, gW.output_lines, gW.draw_calls);
  check("no key: page held for the whole countdown", gW.page_return_ms == 15000);

  printf("\nRESULT: %s (%d failures)\n", gFail ? "FAIL" : "PASS", gFail);
  return gFail ? 1 : 0;
}
