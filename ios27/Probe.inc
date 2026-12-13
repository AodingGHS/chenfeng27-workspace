  // Boot CPU feature advertisement only. Never access PAC keys or change enable bits.
  {
    UINT64 A = READ_SYSREG (id_aa64isar1_el1);
    UINT64 B = READ_SYSREG (S3_0_C0_C6_2);
    Print (L"\nIOS27 CPU CHECK  EL%u (boot CPU only)\n", (UINT32)(DarwinCurrentEl () >> 2));
    Print (L"ISAR1=%016lx ISAR2=%016lx\n", A, B);
    Print (L"APA=%u API=%u GPA=%u GPI=%u APA3=%u GPA3=%u\n",
           (UINT32)((A >> 4) & 15), (UINT32)((A >> 8) & 15),
           (UINT32)((A >> 24) & 15), (UINT32)((A >> 28) & 15),
           (UINT32)((B >> 12) & 15), (UINT32)((B >> 8) & 15));
    Print (L"Photo now. Continuing to CFUM in 20 s.\n");
    gBS->Stall (20000000);
  }
