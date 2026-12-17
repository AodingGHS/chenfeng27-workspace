// SPDX-License-Identifier: BSD-2-Clause-Patent
// Root queue takeover; shared with the host fault-injection harness.
#include "UfsAccessFlags.h"
static bool hostWaitRegister (unsigned offset, uint32_t mask, uint32_t value)
{
  uint64_t deadline;
  clock_interval_to_deadline (100, kMillisecondScale, &deadline);
  do {
    if ((read32 (gHost.hc, offset) & mask) == value) return true;
    IODelay (10);
  } while (mach_absolute_time () < deadline);
  return false;
}

// native-ufs-nostop: leave the list running and only repoint UTRLBA (a deliberate spec violation,
// used once to prove whether the stop/start sequence is what breaks the controller).
static unsigned gNoStop = 0;
// native-ufs-adopt: keep the bootloader's request list exactly as it is - no stop, no restart, no
// UTRLBA write.  Stopping the list is what breaks this controller.
static unsigned gAdoptList = 0;
static uint64_t gAdoptBus = 0;

// Classify the proposed CPU-side page without dereferencing it. Outside the
// loader's allocation does not imply permission to use a firmware page.
[[maybe_unused]] static const char *hostListConflict (uint64_t page, uint64_t base, uint64_t top, uint64_t size)
{
  if (!base || !size || base > ~0ULL - size || top <= base || top > base + size ||
      !page || (page & 4095) || page > ~0ULL - 4096) return "invalid range";
  if (page >= base + size || page + 4096 <= base) return nullptr;
  return page < top ? "kernel data overlap" : "XNU RAM overlap";
}

static uint64_t hostLiveList ()
{
  const uint32_t high = read32 (gHost.hc, 0x54);
  return (uint64_t (high) << 32) | read32 (gHost.hc, 0x50);
}

// Chenfeng: require the same idle, running list at handoff and immediately before use.
static bool hostCheckAdopt (uint64_t expected, const char **why)
{
  if (!expected || (expected & 4095) || expected >= 0x100000000ULL) *why = "invalid firmware list range";
  else if (!(read32 (gHost.hc, 0x34) & 1) || !(read32 (gHost.hc, 0x30) & 1)) *why = "firmware host unavailable";
  else if (hostLiveList () != expected) *why = "firmware list changed";
  else if (!(read32 (gHost.hc, 0x60) & 1)) *why = "adopted list not running";
  else if (read32 (gHost.hc, 0x58) || read32 (gHost.hc, 0x78)) *why = "firmware request outstanding";
  else if (!gNoIS && (read32 (gHost.hc, 0x20) & kUfsFatalStatus)) *why = "firmware controller error";
  else return true;
  return false;
}

static bool hostStopQueue (const char **why)
{
  if (gAdoptList) {
    return hostCheckAdopt (gAdoptBus, why);
  }
  // Confirm the firmware has no active transfer/task before changing its
  // request list or the storage stream's SMMU routing.
  if (!(read32 (gHost.hc, 0x34) & 1) || (read32 (gHost.hc, 0x30) & 0x0f) != 0x0f) {
    recordTransport (kIOReturnNotReady, 15);
    *why = "controller not ready for takeover";
    return false;
  }
  if (read32 (gHost.hc, 0x58) || read32 (gHost.hc, 0x78)) {
    recordTransport (kIOReturnBusy, 15);
    *why = "firmware request outstanding";
    return false;
  }
  if (!gNoIS && (read32 (gHost.hc, 0x20) & kUfsFatalStatus)) {
    recordTransport (kIOReturnIOError, 15);
    *why = "firmware controller error";
    return false;
  }
  hostWrite (0x24, 0);
  // UTRLRSR (0x60): the UTP Transfer Request List Run-Stop register. 0 stops the list; the controller
  // clears bit 0 when the list is stopped. (0x5C is UTRLCLR and 0x70 is UTMRLBA - not this register.)
  if (!gNoStop) {
    hostWrite (0x60, 0);
    if (!hostWaitRegister (0x60, 1, 0)) {
      recordTransport (kIOReturnTimeout, 15);
      *why = "request list stop";
      return false;
    }
  }
  return true;
}

// The request list's physical address: its own page when the port gave it one (RootTransportLayout.h), else region A's offset 0.
static uint64_t gUtrlPhys = 0;

static bool hostStartQueue (const char **why)
{
  if (gAdoptList) {
    return hostCheckAdopt (gAdoptBus, why);
  }
  const uint64_t list = gUtrlPhys ? gUtrlPhys : gHost.phys;
  hostWrite (0x50, static_cast<uint32_t> (list));
  hostWrite (0x54, static_cast<uint32_t> (list >> 32));
  if (read32 (gHost.hc, 0x50) != uint32_t (list) ||
      read32 (gHost.hc, 0x54) != uint32_t (list >> 32)) {
    recordTransport (kIOReturnIOError, 15);
    *why = "request list address";
    return false;
  }
  gRootDiagnostic.isBefore = gNoIS ? 0 : read32 (gHost.hc, 0x20);
  if (!gNoIS) hostWrite (0x20, gRootDiagnostic.isBefore);
  // UTRLRSR (0x60) = 1 publishes the list; the controller reads back 1 once it accepts requests.
  if (!gNoStop) {
    hostWrite (0x60, 1);
    if (!hostWaitRegister (0x60, 1, 1) || !hostWaitRegister (0x30, 3, 3)) {
      recordTransport (kIOReturnTimeout, 15);
      *why = "request list ready";
      return false;
    }
  }
  return true;
}
