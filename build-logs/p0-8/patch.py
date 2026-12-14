from pathlib import Path
import sys
base,stage=map(Path,sys.argv[1:])
assert base!=stage
lib=Path('package/UniXNUPkg/Library/UniXNULib')
def edit(f):
    global src,path
    path=stage/f
    src=(base/f).read_text()
def sub(a,b):
    global src
    assert src.count(a)==1,(path,a,src.count(a))
    src=src.replace(a,b)
def save():path.write_text(src)
edit(lib/'DiagRender.c')
sub('Trace.BuildId = 60603;', 'Trace.BuildId = 60801;')
save()
edit(lib/'Menu.c')
sub('  Count    = Config->EntryCount;', '''  UINT32 P8Ticks = 0, P8Keys = 0;
  CHAR16 P8Line[72];

  Count    = Config->EntryCount;''')
a=src.index('  if (!Countdown)')
b=src.index('  RotateMs =',a)
src=src[:a]+'''  // Diagnostic menu: never choose an entry without a key.
  (VOID)Countdown;
  RemainingMs = -1;

'''+src[b:]
a=src.index('  UniXNUUiDrawStatus (\n    Ui,\n    1,')
b=src.index('  if (Ui->Notice',a)
src=src[:a]+'''  UniXNUUiDrawStatus (Ui, 1, L"KEY 0  S=---- U=----");
'''+src[b:]
a=src.index('  if (RemainingMs == 0)')
b=src.index('  EventCount = 0;',a)
src=src[:a]+'''  Status = gBS->CreateEvent (EVT_TIMER, TPL_CALLBACK, NULL, NULL, &Timer);
  if (EFI_ERROR (Status)) {
    UniXNUUiDrawStatus (Ui, 0, L"TIMER CREATE FAIL");
    return MAX_UINTN;
  }
  Status = gBS->SetTimer (Timer, TimerPeriodic, EFI_TIMER_PERIOD_MILLISECONDS (TICK_MS));
  if (EFI_ERROR (Status)) {
    gBS->CloseEvent (Timer);
    UniXNUUiDrawStatus (Ui, 0, L"TIMER START FAIL");
    return MAX_UINTN;
  }

'''+src[b:]
sub('    if (EFI_ERROR (Status)) {\n      break;\n    }\n\n    Previous', '''    if (EFI_ERROR (Status)) {
      UnicodeSPrint (P8Line, sizeof (P8Line), L"WAIT FAIL %016lx", (UINT64)Status);
      UniXNUUiDrawStatus (Ui, 0, P8Line);
      Selected = MAX_UINTN;
      break;
    }

    Previous''')
a=src.index('      if (RemainingMs > 0)')
b=src.index('      if (!UserActive &&',a)
src=src[:a]+'''      if (++P8Ticks % 10 == 1) {
        UnicodeSPrint (P8Line, sizeof (P8Line), L"60801 MENU tick=%u IN=%u",
                       P8Ticks, (UINT32)HasInput);
        UniXNUUiDrawStatus (Ui, 0, P8Line);
      }

'''+src[b:]
sub('''      if (EFI_ERROR (gST->ConIn->ReadKeyStroke (gST->ConIn, &Key))) {
        continue;
      }''','''      Status = gST->ConIn->ReadKeyStroke (gST->ConIn, &Key);
      if (EFI_ERROR (Status)) {
        UnicodeSPrint (P8Line, sizeof (P8Line), L"READ FAIL %016lx", (UINT64)Status);
        UniXNUUiDrawStatus (Ui, 1, P8Line);
        continue;
      }
      UnicodeSPrint (P8Line, sizeof (P8Line), L"KEY %u S=%04x U=%04x",
                     ++P8Keys, (UINT32)Key.ScanCode, (UINT32)Key.UnicodeChar);
      UniXNUUiDrawStatus (Ui, 1, P8Line);''')
save()
edit(lib/'Main.c')
sub('#include "Internal.h"', '''#include "Internal.h"

STATIC UNIXNU_UI *mP8Ui;
STATIC CONST CHAR16 *mP8Stage;
VOID P8Mark (CONST CHAR16 *Name);
VOID P8Mark (CONST CHAR16 *Name)
{
  mP8Stage = Name;
  if (mP8Ui != NULL) {
    UniXNUUiDrawStatus (mP8Ui, 0, Name);
  }
}''')
sub('    Entry  = &Config.Entries[Index];','''    if (Index >= Config.EntryCount) {
      // Keep the error visible, then reinitialize the menu.
      gBS->Stall (2000000);
      continue;
    }
    mP8Ui = &Ui;
    P8Mark (L"01 SELECT");
    Entry  = &Config.Entries[Index];''')
sub('    Status = UniXNUBootEntry', '''    P8Mark (L"02 BOOT ENTRY");
    Status = UniXNUBootEntry''')
sub('L"\'%s\' returned: %r", Entry->Title, Status','L"%s RET %016lx", mP8Stage, (UINT64)Status')
save()
edit(lib/'Boot.c')
sub('#include "Internal.h"','#include "Internal.h"\nVOID P8Mark (CONST CHAR16 *Name);')
for a,label in [('UniXNUSetEntryVariables (Entry);','03 VARIABLES'),('Status = UniXNUPrepareDeviceTree','04 DEVICE TREE'),('Status = gBS->LocateProtocol (&gUniXNULoaderProtocolGuid','05 FIND LOADER'),('Status = UniXNUStageKexts','06 KEXTS'),('Status = Loader->Boot','07 CALL LOADER')]:
    sub('  '+a,'  P8Mark (L"'+label+'");\n  '+a)
save()
edit(Path('drivers/DarwinBoot/DarwinBootPkg/Driver/DarwinBoot.c'))
for i,(a,label) in enumerate([('if ((Request == NULL) || (Request->Volume','08 DARWINBOOT'),('Status = gBS->HandleProtocol (Request->Volume','09 VOLUME'),('Status = ReadFile (Root, Request->KernelPath','10 READ KERNEL'),('Status = ParseKernel (Image, ImageSize','11 PARSE KERNEL'),('Status = ReadFile (Root, TreePath, SIZE_16MB, &Tree,','12 READ ADT'),('Status = ReadFile (Root, TreePath, SIZE_16MB, &TrustCaches','13 READ TRUSTCACHE'),('Status = ReadBootVideo (Video);','14 VIDEO / MEMORY'),('Status = GetMap (&Map, &Capacity, &MapSize, &Key, &Stride);','15 BEFORE MAP')]):
    k=src.index('\n  '+a,src.index('  (VOID)This;'))
    src=src[:k]+'\n  DiagDraw (L"P8 '+label+'", '+str(i)+');'+src[k:]
save()

