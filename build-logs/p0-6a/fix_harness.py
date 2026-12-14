#!/usr/bin/env python3
"""Fix the host harness: include GraphicsOutput.h, use designated initializers for the
EDK II protocol structs, remove the leftover no-op line."""
import pathlib
p = pathlib.Path('/mnt/e/新建文件夹 (2)/build-logs/p0-6a/page_host_test.c')
t = p.read_text()

t = t.replace('#include <Uefi.h>', '#include <Uefi.h>\n#include <Protocol/GraphicsOutput.h>')

# OutputString: drop the leftover junk line
t = t.replace('  if (strstr((char *)0, "") == NULL) { /* no-op, keep -O0 */ }\n', '')

# ConOut initializer -> designated
old_out = '''static EFI_SIMPLE_TEXT_OUTPUT_MODE  gOutMode = { 0, 0, 0, 0, 0 };
static EFI_SIMPLE_TEXT_OUTPUT_PROTOCOL gConOut = {
  0, MockResetOut, MockOutputString, NULL, NULL, MockQueryMode, MockSetAttribute,
  MockClearScreen, MockSetCursor, MockEnableCursor, &gOutMode
};'''
new_out = '''static EFI_SIMPLE_TEXT_OUTPUT_MODE  gOutMode = { 0, 0, 0, 0, 0, 0 };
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
};'''
assert old_out in t
t = t.replace(old_out, new_out)

old_in = 'static EFI_SIMPLE_TEXT_INPUT_PROTOCOL gConIn = { MockResetIn, MockReadKeyStroke, 0 };'
new_in = '''static EFI_SIMPLE_TEXT_INPUT_PROTOCOL gConIn = {
  .Reset = MockResetIn,
  .ReadKeyStroke = MockReadKeyStroke,
  .WaitForKey = NULL
};'''
assert old_in in t
t = t.replace(old_in, new_in)

# silence unused-parameter warnings
t = t.replace('static EFI_STATUS EFIAPI MockStall (UINTN us) { gW.now_ms += us / 1000; return EFI_SUCCESS; }',
              'static EFI_STATUS EFIAPI MockStall (UINTN us) { (void)0; gW.now_ms += us / 1000; return EFI_SUCCESS; }')
p.write_text(t)
print('harness patched')
