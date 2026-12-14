#include <assert.h>
#include <stdlib.h>
#include <stdio.h>
#include <string.h>
#undef NULL
#include <Uefi.h>
#include <Protocol/SimpleFileSystem.h>
#include <Guid/FileInfo.h>
#include <Library/DevicePathLib.h>
#include <Protocol/UniXNUDiag.h>
#include "VolTrace.h"
#define ZeroMem(p,n) memset(p,0,n)
#define CompareMem memcmp
#define AllocateZeroPool(n) calloc(1,n)
#define AllocatePool malloc
#define FreePool free
static struct {VENDOR_DEVICE_PATH v; EFI_DEVICE_PATH_PROTOCOL end;} dp={
 {{1,4,{20,0}}, {0xa9c6827c,0x1bd8,0x410c,{0x88,0x5a,0xc4,0x65,0,0xf7,0xd8,0x36}}},{127,255,{4,0}}};
#define H(n) ((EFI_HANDLE)(UINTN)(n))
#define DevicePathFromHandle(h) ((h)==H(6)?&dp.v.Header:NULL)
#define DevicePathType(p) ((p)->Type)
#define DevicePathSubType(p) ((p)->SubType)
#define DevicePathNodeLength(p) ((p)->Length[0]+256*(p)->Length[1])
#define NextDevicePathNode(p) ((EFI_DEVICE_PATH_PROTOCOL*)((UINT8*)(p)+DevicePathNodeLength(p)))
#define IsDevicePathEnd(p) ((p)->Type==127 && (p)->SubType==255)
#include "VolTrace.inc"
static void UnicodeSPrint(CHAR16 *p,UINTN cap,CONST CHAR16 *f,...){
 char fmt[100],s[100]; int i=0;
 while(*f){fmt[i]=*f=='a'&&i>0&&fmt[i-1]=='%'?'s':(char)*f;i++;f++;}
 fmt[i]=0;
 __builtin_va_list v; __builtin_va_start(v,f);
 int n=vsnprintf(s,sizeof s,fmt,v); __builtin_va_end(v);
 assert(n>=0 && n<cap/2 && n<48);
 for(i=0;i<=n;i++)p[i]=s[i];
}
#include "VolDisplay.inc"
static EFI_BOOT_SERVICES bs,*gBS=&bs;
EFI_GUID gEfiFileInfoGuid,gEfiSimpleFileSystemProtocolGuid;
static EFI_SIMPLE_FILE_SYSTEM_PROTOCOL fs;
static EFI_FILE_PROTOCOL file;
static int fault;
static EFI_STATUS EFIAPI hp(EFI_HANDLE h,EFI_GUID*g,VOID**p){*p=&fs;return fault==1?EFI_UNSUPPORTED:0;}
static EFI_STATUS EFIAPI root(EFI_SIMPLE_FILE_SYSTEM_PROTOCOL*f,EFI_FILE_PROTOCOL**p){*p=&file;return fault==2?EFI_NO_MEDIA:0;}
static EFI_STATUS EFIAPI op(EFI_FILE_PROTOCOL*f,EFI_FILE_PROTOCOL**p,CHAR16*s,UINT64 m,UINT64 a){*p=&file;return fault==3?EFI_NOT_FOUND:0;}
static EFI_STATUS EFIAPI cl(EFI_FILE_PROTOCOL*f){return 0;}
static EFI_STATUS EFIAPI info(EFI_FILE_PROTOCOL*f,EFI_GUID*g,UINTN*n,VOID*p){
 *n=sizeof(EFI_FILE_INFO);
 if(!p)return fault==4?EFI_ACCESS_DENIED:EFI_BUFFER_TOO_SMALL;
 ZeroMem(p,*n); ((EFI_FILE_INFO*)p)->FileSize=469;
 return fault==5?EFI_VOLUME_CORRUPTED:0;
}
static EFI_STATUS EFIAPI rd(EFI_FILE_PROTOCOL*f,UINTN*n,VOID*p){return fault==6?EFI_DEVICE_ERROR:0;}
#include "read.inc"
typedef struct {EFI_HANDLE Volume; char Error[96]; UINTN EntryCount;} UNIXNU_CONFIG;
typedef int TOML_NODE;
static UNIXNU_DIAG_TRACE gDiagConfig;
#define PcdGetPtr(x) L"\\EFI\\UniXNU\\unixnu.toml"
#define DiagConfigFail(...) ((void)0)
#define UniXNULog(...) ((void)0)
#define TomlParse(...) (fault==7?EFI_INVALID_PARAMETER:0)
#define ConfigError(c,...) ((c)->Error[0]=1)
#define ApplyRoot(c,r) ((c)->Error[0]=(fault==8))
#define TomlFree(r) ((void)0)
#include "try.inc"
static UNIXNU_CONFIG cfg;
static void reset(void){
 ZeroMem(&cfg,sizeof cfg); ZeroMem(&gP6,sizeof gP6); ZeroMem(&gDiagConfig,sizeof gDiagConfig);
 gDiagConfig.BuildId=60603; gDiagConfig.TracePresent=1;gDiagConfig.LastBlock=184153;
 gDiagConfig.BlockIoState=UniXNUStateOk;
}
static void show(int print){
 CHAR16 lines[22][56]; memset(lines,0xab,sizeof lines);
 assert(UniXNUDiagFormat(&gDiagConfig,lines)==20);
 P6Display(lines);
 for(int i=0;i<20;i++){
   int j=0;while(j<56&&lines[i][j]){if(print)putchar(lines[i][j]);j++;}
   assert(j<56);if(print)puts("");
 }
}
int main(void){
 bs.HandleProtocol=hp;fs.OpenVolume=root;file.Open=op;file.Close=cl;file.GetInfo=info;file.Read=rd;
 reset();fault=1;assert(!TryVolume(&cfg,H(1)));
 gP6.Enumerated=1;gP6.Count=6;
 for(fault=1;fault<=6;fault++)assert(!TryVolume(&cfg,H(fault)));
 EFI_STATUS codes[]={EFI_UNSUPPORTED,EFI_UNSUPPORTED,EFI_NO_MEDIA,EFI_NOT_FOUND,EFI_ACCESS_DENIED,EFI_VOLUME_CORRUPTED,EFI_DEVICE_ERROR};
 const char *ops[]={"SFS","SFS","ROOT","OPEN","SIZE","INFO","READ"};
 for(int i=0;i<7;i++)assert(gP6.Rows[i].Code==codes[i]&&!strcmp(gP6.Rows[i].Op,ops[i]));
 assert(gP6.Rows[1].Duplicate&&gP6.Matches==1&&!gP6.Parsed);
 gDiagConfig.SourceKind=UniXNUConfigSourceBuiltin;gDiagConfig.EntryCount=4;show(1);
 reset();fault=1;assert(!TryVolume(&cfg,H(1)));gP6.Enumerated=1;fault=0;
 assert(TryVolume(&cfg,H(6))&&gP6.Selected==1&&gP6.Rows[1].Bytes==469&&gP6.Rows[1].Path=='R');show(0);
 reset();fault=7;assert(!TryVolume(&cfg,H(6))&&gP6.ParseCode==EFI_INVALID_PARAMETER&&!gP6.Applied);show(0);
 reset();fault=8;assert(TryVolume(&cfg,H(6))&&gP6.Invalid);show(0);
 reset();fault=3;gP6.Enumerated=1;for(int i=1;i<100;i++)assert(!TryVolume(&cfg,H(i)));
 fault=0;assert(TryVolume(&cfg,H(6))&&gP6.Selected==100&&gP6.Extra.Bytes==469);show(0);
 dp.end.Type=4;assert(P6Path(H(6))=='C');dp.v.Guid.Data1++;assert(P6Path(H(6))=='?');
 reset();gP6.EnumCode=EFI_NOT_FOUND;gP6.Enumerated=1;show(0);
 puts("PASS stages, duplicate, target, success, parse, semantic, overflow, child, unknown, enum error");
}

