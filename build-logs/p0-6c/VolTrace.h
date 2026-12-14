// App-local. Never exported through the driver protocol.
typedef struct {
  EFI_HANDLE Handle;
  CONST CHAR8 *Op;
  EFI_STATUS Code;
  UINTN Bytes;
  CHAR8 Path;
  BOOLEAN Duplicate;
  BOOLEAN HasCode;
} P6_ROW;

typedef struct {
  P6_ROW Rows[7], Extra;
  P6_ROW *Active;
  BOOLEAN Enumerated, Parsed, Applied, Invalid;
  EFI_STATUS EnumCode, ParseCode;
  UINTN Count, Tried, Matches, Selected;
} P6_TRACE;

extern P6_TRACE gP6;

VOID P6Step (CONST CHAR8 *Op);
VOID P6Error (EFI_STATUS Code);
