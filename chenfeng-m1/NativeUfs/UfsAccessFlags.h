// SPDX-License-Identifier: BSD-2-Clause-Patent
#pragma once
// Boot-arg switches shared by the queue and command paths (see RootCommands.h).
// native-ufs-nois: never touch the interrupt status register IS (0x20); completion is read from OCS.
// native-ufs-noread: touch no MMIO at all between the doorbell write and the completion.
static unsigned gNoIS = 0;
static unsigned gNoRead = 0;
