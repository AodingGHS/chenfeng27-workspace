#include <assert.h>
#include <stdio.h>
#include <string.h>
#undef NULL
#include <Uefi.h>
#include <Protocol/SimpleTextInEx.h>
#include <stdarg.h>
#define TICK_MS 100
#define EFI_TIMER_PERIOD_MILLISECONDS(m) ((UINT64)(m)*10000)
#define DEFAULT_ROTATE_SEC 2
typedef struct {CHAR16 Notice[128];} UNIXNU_UI;
typedef struct {UINTN DefaultIndex,EntryCount,RotateSeconds; } UNIXNU_CONFIG;
static EFI_BOOT_SERVICES bs,*gBS=&bs;
static EFI_SIMPLE_TEXT_INPUT_PROTOCOL in;
static EFI_SYSTEM_TABLE st,*gST=&st;
static int t,n,mode,keys,pulse;
static EFI_INPUT_KEY key;
#define CountInputDevices() (st.ConIn!=NULL)
#define UniXNUUiDrawFrame(...)
#define UniXNUUiDrawEntry(...)
#define DrawCountdown(...)
#define UniXNULog(...)
static void UniXNUUiDrawStatus(UNIXNU_UI *ui,UINTN row,const CHAR16 *s){
 if(!row&&s[0]=='6')pulse++;
 if(row==1&&s[0]=='K')keys++;
}
static void UnicodeSPrint(CHAR16*p,UINTN cap,const CHAR16*fmt,...){
 char f[100],o[128];int i=0;while(*fmt)f[i++]=*fmt++;f[i]=0;
 va_list v;va_start(v,fmt);int len=vsnprintf(o,sizeof o,f,v);va_end(v);
 assert(len>=0&&len<cap/2);for(i=0;i<=len;i++)p[i]=o[i];
}
static EFI_STATUS EFIAPI create(UINT32 a,EFI_TPL b,EFI_EVENT_NOTIFY c,VOID*d,EFI_EVENT*e){*e=(VOID*)1;return mode==1?EFI_DEVICE_ERROR:0;}
static EFI_STATUS EFIAPI set(EFI_EVENT a,EFI_TIMER_DELAY b,UINT64 c){return mode==2?EFI_DEVICE_ERROR:0;}
static EFI_STATUS EFIAPI closeEv(EFI_EVENT a){return 0;}
static EFI_STATUS EFIAPI waitEv(UINTN count,EFI_EVENT*events,UINTN*index){
 assert(count==(st.ConIn?2:1));if(++t>1300)return EFI_DEVICE_ERROR;
 *index=(t>1290&&st.ConIn)?1:0;return 0;}
static EFI_STATUS EFIAPI readKey(EFI_SIMPLE_TEXT_INPUT_PROTOCOL*a,EFI_INPUT_KEY*k){
 n++;*k=key;return mode==3?EFI_NOT_READY:0;}
#include "menu.inc"
static void run(int m,int scan,int ch,int expect){
 UNIXNU_CONFIG c={0,1,0};UNIXNU_UI u={0};mode=m;t=n=pulse=keys=0;key.ScanCode=scan;key.UnicodeChar=ch;
 st.ConIn=m==4?NULL:&in;UINTN r=UniXNUMenuRun(&u,&c,0);
 assert(r==(expect?0:MAX_UINTN));
 if(m==0){assert(pulse==129&&keys==1+n&&n==(expect?1:10));}
 if(m==4)assert(pulse==130&&n==0);
 printf("PASS mode=%d scan=%04x char=%04x pulses=%d reads=%d select=%d\n",m,scan,ch,pulse,n,expect);
}
int main(void){
 bs.CreateEvent=create;bs.SetTimer=set;bs.CloseEvent=closeEv;bs.WaitForEvent=waitEv;in.ReadKeyStroke=readKey;
 run(0,SCAN_UP,0,0);run(0,SCAN_DOWN,0,0);run(0,0x123,0,0);run(0,0,13,1);run(0,SCAN_SUSPEND,0,1);
 run(0,SCAN_RIGHT,0,1);run(0,0,'1',1);run(0,0,' ',1);run(0,0,10,1);
 for(int i=1;i<=4;i++)run(i,0,0,0);
}
