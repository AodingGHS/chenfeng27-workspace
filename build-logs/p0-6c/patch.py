from pathlib import Path
import sys,shutil
here=Path(__file__).parent
src,out=map(Path,sys.argv[1:])
assert src.resolve()!=out.resolve()
for f in ('VolTrace.h','VolTrace.inc','VolDisplay.inc'):
    shutil.copyfile(here/f,out/f)
for f in ('Config.c','Volume.c','DiagRender.c'):
    t=(src/f).read_text()
    def sub(a,b):
        global t
        assert a in t,a
        t=t.replace(a,b,1)
    sub('#include "Internal.h"','#include "Internal.h"\n#include "VolTrace.h"')
    if f=='Config.c':
        sub('STATIC\nBOOLEAN\nTryVolume','#include "VolTrace.inc"\n\nSTATIC\nBOOLEAN\nTryVolume')
        a=t.index('  Status = UniXNUReadFile',t.index('TryVolume ('))
        b=t.index('\n',a)
        t=t[:a]+'  P6Begin (Volume);\n'+t[a:b]+'\n  P6End (Status, Size);'+t[b:]
        sub('gDiagConfig.TomlStatus = Status;', '''gDiagConfig.TomlStatus = Status;
  gP6.Parsed = TRUE;
  gP6.ParseCode = Status;''')
        sub('gDiagConfig.ApplyState = UniXNUStateOk;', '''gDiagConfig.ApplyState = UniXNUStateOk;
  gP6.Applied = TRUE;
  gP6.Invalid = Config->Error[0] != 0;
  gP6.Selected = gP6.Tried;''')
        sub('  UniXNUConfigDiagReset ();','  UniXNUConfigDiagReset ();\n  ZeroMem (&gP6, sizeof (gP6));')
        a=t.index('\n',t.index('Status = gBS->LocateHandleBuffer (ByProtocol, &gEfiSimpleFileSystemProtocolGuid',t.index('ZeroMem (&gP6')))
        t=t[:a]+'''
    gP6.Enumerated = TRUE;
    gP6.EnumCode = Status;
    gP6.Count = EFI_ERROR (Status) ? 0 : Count;'''+t[a:]
    if f=='Volume.c':
        for op,line in [('SFS','Status = gBS->HandleProtocol (Volume'),('ROOT','return Fs->OpenVolume'),('OPEN','Status = Root->Open'),('SIZE','Status = File->GetInfo (File, &gEfiFileInfoGuid, &Size, NULL)'),('POOL','Info = AllocatePool (Size)'),('INFO','Status = File->GetInfo (File, &gEfiFileInfoGuid, &Size, Info)'),('DIR','if ((Info->Attribute & EFI_FILE_DIRECTORY)'),('DATA','Data = AllocateZeroPool (ReadSize + 1)'),('READ','Status = File->Read')]:
            sub('  '+line,'  P6Step ("'+op+'");\n  '+line)
        for a,c in [('if (Status != EFI_BUFFER_TOO_SMALL) {','Status'),('if (Info == NULL) {','EFI_OUT_OF_RESOURCES'),('if (EFI_ERROR (Status)) {\n    FreePool (Info);','Status')]:
            sub(a,a.replace('{','{\n    P6Error ('+c+');'))
    if f=='DiagRender.c':
        sub('#define UNIXNU_DIAG_SECONDS','#include "VolDisplay.inc"\n\n#define UNIXNU_DIAG_SECONDS')
        sub('    Trace.BuildId      = 60602;\n','')
        sub('  Count = UniXNUDiagFormat (&Trace, Lines);','''  Trace.BuildId = 60603;
  Count = UniXNUDiagFormat (&Trace, Lines);
  if (Count == 20) {
    P6Display (Lines);
  }''')
    (out/f).write_text(t)
