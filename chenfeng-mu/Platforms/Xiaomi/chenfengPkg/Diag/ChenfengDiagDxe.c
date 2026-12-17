/** @file
  chenfeng 诊断驱动：把 Mu-Silicium SEC 记录的 x0（设备树指针）和 /chosen 里的
  initrd 信息打到屏幕上，然后停一会儿方便拍照。

  输出走 SerialPortWrite（平台把它映射到 FrameBufferSerialPortLib，就是 DEBUG 日志
  用的那条路），因为 chenfeng 上没有 UART，而 gST->ConOut 也不保证接在屏上。

  SPDX-License-Identifier: BSD-2-Clause
**/

#include <Uefi.h>

#include <Library/BaseLib.h>
#include <Library/BaseMemoryLib.h>
#include <Library/DebugLib.h>
#include <Library/FdtLib.h>
#include <Library/HobLib.h>
#include <Library/PrintLib.h>
#include <Library/SerialPortLib.h>
#include <Library/UefiBootServicesTableLib.h>
#include <Library/UefiDriverEntryPoint.h>
#include <Library/UefiLib.h>

// Mu-Silicium SEC 把入口 x0 以 UINT64 存进这个 HOB（与 UniXNURamDiskDxe 相同）
STATIC CONST EFI_GUID  mEntryArgHobGuid = {
  0xDAEE82E6, 0x8090, 0x4E72, { 0xBF, 0xB9, 0x78, 0xC1, 0x3C, 0xD4, 0xE3, 0x59 }
};

STATIC CHAR8  mBuf[2048];
STATIC UINTN  mUsed;

STATIC
VOID
Say (
  IN CONST CHAR8  *Format,
  ...
  )
{
  VA_LIST  Args;
  UINTN    Left;
  UINTN    Len;

  if (mUsed >= sizeof (mBuf) - 1) {
    return;
  }

  Left = sizeof (mBuf) - mUsed;
  VA_START (Args, Format);
  Len = AsciiVSPrint (mBuf + mUsed, Left, Format, Args);
  VA_END (Args);

  mUsed += (Len < Left) ? Len : (Left - 1);
}

STATIC
BOOLEAN
ReadInitrdProp (
  IN  CONST VOID  *Fdt,
  IN  INT32       Chosen,
  IN  CONST CHAR8 *Name,
  OUT UINT64      *Value
  )
{
  CONST VOID  *Prop;
  INT32       Len;

  *Value = 0;
  Prop   = FdtGetProp (Fdt, Chosen, Name, &Len);
  if (Prop == NULL) {
    Say ("  %a: ABSENT\r\n", Name);
    return FALSE;
  }

  if (Len == 4) {
    *Value = Fdt32ToCpu (ReadUnaligned32 (Prop));
    Say ("  %a: len=4 value=0x%x\r\n", Name, (UINT32)*Value);
  } else if (Len == 8) {
    *Value = Fdt64ToCpu (ReadUnaligned64 (Prop));
    Say ("  %a: len=8 value=0x%lx\r\n", Name, *Value);
  } else {
    Say ("  %a: len=%d (unexpected)\r\n", Name, Len);
    return FALSE;
  }

  return TRUE;
}

/**
  诊断入口：打印交接信息到屏幕，停留 20 秒后返回。
**/
EFI_STATUS
EFIAPI
ChenfengDiagEntry (
  IN EFI_HANDLE          ImageHandle,
  IN EFI_SYSTEM_TABLE    *SystemTable
  )
{
  EFI_HOB_GUID_TYPE  *Hob;
  UINT64             Dtb;
  UINT64             Start;
  UINT64             End;
  INT32              Chosen;
  INT32              Len;
  CONST VOID         *Prop;
  UINT8              *Bytes;
  UINTN              Index;
  UINTN              Copy;
  CHAR8              BootArgs[129];

  mUsed = 0;
  Say ("\r\n\r\n===== CHENFENG DIAG =====\r\n");

  Hob = GetFirstGuidHob (&mEntryArgHobGuid);
  if (Hob == NULL) {
    Say ("entry-arg HOB: MISSING (SEC did not publish x0)\r\n");
  } else if (GET_GUID_HOB_DATA_SIZE (Hob) < sizeof (UINT64)) {
    Say ("entry-arg HOB: too small (%u bytes)\r\n", (UINT32)GET_GUID_HOB_DATA_SIZE (Hob));
  } else {
    Dtb = ReadUnaligned64 ((CONST UINT64 *)GET_GUID_HOB_DATA (Hob));
    Say ("x0 = 0x%lx (hob %u bytes)\r\n", Dtb, (UINT32)GET_GUID_HOB_DATA_SIZE (Hob));
    if ((Dtb == 0) || ((Dtb & 3) != 0) || (FdtCheckHeader ((VOID *)(UINTN)Dtb) != 0)) {
      Say ("  -> x0 is not a valid FDT\r\n");
    } else {
      Say ("  -> FDT ok, totalsize 0x%x\r\n", (UINT32)FdtTotalSize ((VOID *)(UINTN)Dtb));
      Chosen = FdtPathOffset ((VOID *)(UINTN)Dtb, "/chosen");
      Say ("  /chosen offset = %d\r\n", Chosen);
      if (Chosen < 0) {
        Say ("  -> no /chosen in this FDT\r\n");
      } else {
        if (ReadInitrdProp ((VOID *)(UINTN)Dtb, Chosen, "linux,initrd-start", &Start) &&
            ReadInitrdProp ((VOID *)(UINTN)Dtb, Chosen, "linux,initrd-end", &End))
        {
          if (End <= Start) {
            Say ("  initrd range invalid: start=0x%lx end=0x%lx\r\n", Start, End);
          } else {
            Say ("  initrd size = 0x%lx\r\n", End - Start);
            if (End - Start < 16) {
              Say ("  initrd too small for a 16-byte header dump\r\n");
            } else {
              Bytes = (UINT8 *)(UINTN)Start;
              Say ("  initrd first 16:");
              for (Index = 0; Index < 16; Index++) {
                Say (" %02x", Bytes[Index]);
              }
              Say ("\r\n");
            }
          }
        }

        Prop = FdtGetProp ((VOID *)(UINTN)Dtb, Chosen, "bootargs", &Len);
        if (Prop == NULL) {
          Say ("  bootargs: ABSENT\r\n");
        } else if (Len <= 0) {
          Say ("  bootargs: EMPTY\r\n");
        } else {
          Copy = ((UINTN)Len < sizeof (BootArgs) - 1) ? (UINTN)Len : (sizeof (BootArgs) - 1);
          CopyMem (BootArgs, Prop, Copy);
          BootArgs[Copy] = 0;
          Say ("  bootargs (%d, shown %u): %a\r\n", Len, (UINT32)Copy, BootArgs);
        }
      }
    }
  }

  Say ("===== END DIAG, holds 20 s =====\r\n");
  SerialPortWrite ((UINT8 *)mBuf, mUsed);

  gBS->Stall (20 * 1000000);

  return EFI_SUCCESS;
}
