UINTN
UniXNUMenuRun (
  IN UNIXNU_UI      *Ui,
  IN UNIXNU_CONFIG  *Config,
  IN BOOLEAN    Countdown
  )
{
  EFI_STATUS     Status;
  EFI_EVENT      Timer;
  EFI_EVENT      Events[2];
  UINTN          EventCount;
  UINTN          Signaled;
  EFI_INPUT_KEY  Key;
  UINTN          Selected;
  UINTN          Previous;
  UINTN          Index;
  BOOLEAN        HasInput;
  BOOLEAN        UserActive;
  INTN           RemainingMs;
  UINTN          RotateMs;
  UINTN          RotateAccum;
  INTN           LastShownSecond;
  UINTN          Count;

  UINT32 P8Ticks = 0, P8Keys = 0;
  CHAR16 P8Line[72];

  Count    = Config->EntryCount;
  Selected = Config->DefaultIndex;
  HasInput = (CountInputDevices () > 0);

  // Diagnostic menu: never choose an entry without a key.
  (VOID)Countdown;
  RemainingMs = -1;

  RotateMs = Config->RotateSeconds * 1000;
  if (!HasInput && (RotateMs == 0)) {
    RotateMs = DEFAULT_ROTATE_SEC * 1000;
  }

  UniXNUUiDrawFrame (Ui, Config);
  for (Index = 0; Index < Count; Index++) {
    UniXNUUiDrawEntry (Ui, Config, Index, Index == Selected);
  }

  UniXNUUiDrawStatus (Ui, 1, L"KEY 0  S=---- U=----");
  if (Ui->Notice[0] != L'\0') {
    UniXNUUiDrawStatus (Ui, 2, Ui->Notice);
  }

  UniXNULog (
    "menu: shown %u entries, default %u '%a', timeout %d ms, input %a, rotate %u ms",
    (UINT32)Count,
    (UINT32)Config->DefaultIndex,
    (Config->Entries[Config->DefaultIndex].Id != NULL) ? Config->Entries[Config->DefaultIndex].Id : "?",
    (INT32)RemainingMs,
    HasInput ? "yes" : "no",
    (UINT32)RotateMs
    );

  Status = gBS->CreateEvent (EVT_TIMER, TPL_CALLBACK, NULL, NULL, &Timer);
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

  EventCount = 0;
  Events[EventCount++] = Timer;
  if (gST->ConIn != NULL) {
    Events[EventCount++] = gST->ConIn->WaitForKey;
  }

  UserActive      = FALSE;
  RotateAccum     = 0;
  LastShownSecond = -2;
  for ( ; ;) {
    INTN  Second = (RemainingMs < 0) ? -1 : (RemainingMs + 999) / 1000;

    if (Second != LastShownSecond) {
      DrawCountdown (Ui, Config, RemainingMs, HasInput);
      LastShownSecond = Second;
    }

    Status = gBS->WaitForEvent (EventCount, Events, &Signaled);
    if (EFI_ERROR (Status)) {
      UnicodeSPrint (P8Line, sizeof (P8Line), L"WAIT FAIL %016lx", (UINT64)Status);
      UniXNUUiDrawStatus (Ui, 0, P8Line);
      Selected = MAX_UINTN;
      break;
    }

    Previous = Selected;
    if (Signaled == 0) {
      if (++P8Ticks % 10 == 1) {
        UnicodeSPrint (P8Line, sizeof (P8Line), L"60801 MENU tick=%u IN=%u",
                       P8Ticks, (UINT32)HasInput);
        UniXNUUiDrawStatus (Ui, 0, P8Line);
      }

      if (!UserActive && (RotateMs > 0) && (Count > 1)) {
        RotateAccum += TICK_MS;
        if (RotateAccum >= RotateMs) {
          RotateAccum = 0;
          Selected    = (Selected + 1) % Count;
        }
      }
    } else {
      Status = gST->ConIn->ReadKeyStroke (gST->ConIn, &Key);
      if (EFI_ERROR (Status)) {
        UnicodeSPrint (P8Line, sizeof (P8Line), L"READ FAIL %016lx", (UINT64)Status);
        UniXNUUiDrawStatus (Ui, 1, P8Line);
        continue;
      }
      UnicodeSPrint (P8Line, sizeof (P8Line), L"KEY %u S=%04x U=%04x",
                     ++P8Keys, (UINT32)Key.ScanCode, (UINT32)Key.UnicodeChar);
      UniXNUUiDrawStatus (Ui, 1, P8Line);

      if (!UserActive) {
        //
        // The first key takes over: no more countdown or rotation, and the
        // highlight returns to the default before the key applies.
        //
        UserActive  = TRUE;
        RemainingMs = -1;
        Selected    = Config->DefaultIndex;
      }

      if ((Key.ScanCode == SCAN_UP) || (Key.UnicodeChar == L'k')) {
        Selected = (Selected + Count - 1) % Count;
      } else if ((Key.ScanCode == SCAN_DOWN) || (Key.UnicodeChar == L'j')) {
        Selected = (Selected + 1) % Count;
      } else if (Key.ScanCode == SCAN_HOME) {
        Selected = 0;
      } else if (Key.ScanCode == SCAN_END) {
        Selected = Count - 1;
      } else if ((Key.UnicodeChar >= L'1') && (Key.UnicodeChar <= L'9') && ((UINTN)(Key.UnicodeChar - L'1') < Count)) {
        Selected = Key.UnicodeChar - L'1';
        UniXNULog ("menu: key %c, booting %u", Key.UnicodeChar, (UINT32)Selected);
        break;
      } else if ((Key.UnicodeChar == CHAR_CARRIAGE_RETURN) || (Key.UnicodeChar == CHAR_LINEFEED) ||
                 (Key.UnicodeChar == L' ') || (Key.ScanCode == SCAN_RIGHT) || (Key.ScanCode == SCAN_SUSPEND))
      {
        UniXNULog ("menu: enter, booting %u", (UINT32)Selected);
        break;
      }
    }

    if (Selected != Previous) {
      UniXNUUiDrawEntry (Ui, Config, Previous, FALSE);
      UniXNUUiDrawEntry (Ui, Config, Selected, TRUE);
    }
  }

  gBS->SetTimer (Timer, TimerCancel, 0);
  gBS->CloseEvent (Timer);
  return Selected;
}