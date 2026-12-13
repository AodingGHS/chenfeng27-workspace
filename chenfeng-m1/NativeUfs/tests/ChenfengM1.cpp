// SPDX-License-Identifier: BSD-2-Clause-Patent
#include <initializer_list>
#include "RootCommandsBridge.cpp"
#include "../CompletionWait.h"
static uint32_t regs[64];
static unsigned reads;
static uint64_t mmio(unsigned op, uint64_t offset, uint64_t, void *) {
  assert(op == 0 && offset < sizeof regs); // never write, ring, or touch DMA
  ++reads;
  return regs[offset / 4];
}
struct Frozen {
  unsigned pauses = 0;
  unsigned doorbell() { return 1; }
  unsigned interrupt() { return 0; }
  unsigned completedOcs() { assert(false); return 15; }
  bool expired() { return false; }
  void delay() { ++pauses; }
};
int main() {
  constexpr uint64_t base=0x8c007c000ULL, size=0x200000000ULL;
  // Historical boot_args address is a lower bound on topOfKernelData.
  constexpr uint64_t top=0x8c40b4000ULL;
  assert(!strcmp(hostListConflict(0x8c22f1000ULL,base,top,size),"kernel data overlap"));
  assert(!strcmp(hostListConflict(top,base,top,size),"XNU RAM overlap"));
  assert(hostListConflict(base,base,top,size) && hostListConflict(base+size-4096,base,top,size));
  assert(!hostListConflict(base-4096,base,top,size) && !hostListConflict(base+size,base,top,size));
  assert(hostListConflict(0,base,top,size) && hostListConflict(4096,base,top,~0ULL));
  assert(hostListConflict(4097,base,top,size) && hostListConflict(4096,base,base,size));
  puts("PASS: historical kernel overlap, RAM boundaries, invalid range and overflow");
  for (uint32_t n : {0U,1U,2U,3U,4U,0xffffffffU}) {
    auto parse = [n](const char *key, void *dst, unsigned size) {
      assert(!strcmp(key,"native-ufs-wait") && size==sizeof n);
      memcpy(dst,&n,size); return true;
    };
    assert(ufsBootWaitMode(parse)==(n<=3 ? n : kUfsWaitSpin));
  }
  assert(ufsBootWaitMode([](const char*,void*,unsigned){return false;})==kUfsWaitSpin);
  for (bool irq : {false,true})
    assert(ufsWaitStep(kUfsWaitPoll,irq,true,true,100,1)==UfsWaitStep::Pause);
  unsigned ticks=0;
  assert(!ufsWaitUntil(5,10,[&](){++ticks; return 1U;}));
  assert(ticks==10 && ufsWaitUntil(15,5,[&](){return ++ticks;}));
  Frozen f; UfsTransferPoll p; gPollLimit=8;
  assert(pollUfsTransfer(f,p)==UfsTransferEnd::Timeout && f.pauses==8);
  puts("PASS: mode parser, IRQ independence, frozen time and poll cap");
  ufs_test_reset(mmio,0xcbec9000);
  gAdoptList=1; gAdoptBus=0xc22f1000;
  regs[0x50/4]=gAdoptBus;
  regs[0x34/4]=regs[0x30/4]=regs[0x60/4]=1;
  assert(ufs_test_stop_queue() && ufs_test_start_queue());
  for(unsigned off : {0x50U,0x54U,0x34U,0x30U,0x60U,0x58U,0x78U,0x20U}) {
    auto &v=regs[off/4]; auto old=v;
    v ^= off==0x20 ? kUfsFatalStatus : 1U;
    assert(!ufs_test_stop_queue() && !ufs_test_start_queue());
    v=old;
  }
  const char *why=nullptr;
  assert(!hostCheckAdopt(0,&why) && !hostCheckAdopt(0x100000000ULL,&why));
  assert(!hostCheckAdopt(gAdoptBus+1,&why) && !hostCheckAdopt(0xc22cf000,&why));
  puts("PASS: live address, alignment, 32-bit limit, running, idle, fatal status, no writes");
  ufs_test_slots(1);
  alignas(4096) uint8_t page[4096]={};
  gSlotGeom[0].utrd=gFirmwareEntry=page;
  assert(hostCheckSlot(ufsSlot(0)));
  const unsigned before=reads;
  for(unsigned n=0;n<8;++n) {
    auto s=ufsSlot(0);
    switch(n) {
      case 0: s.ucd=nullptr; break;
      case 1: s.utrd++; break;
      case 2: s.data++; break;
      case 3: s.ucdPhys++; break;
      case 4: s.dataPhys++; break;
      case 5: s.index++; break;
      case 6: s.bit++; break;
      case 7: s.entry++; break;
    }
    gHost.poisoned=false; gHost.ready=true;
    assert(!hostClearUcd(s) && gHost.poisoned && !gHost.ready);
    gHost.poisoned=false; gHost.ready=true;
    uint64_t deadline=0; uint32_t ocs=0;
    assert(hostIssue(s,0,0,100,&deadline,&ocs)==kIOReturnBadArgument && gHost.poisoned);
  }
  assert(reads==before);
  puts("PASS: eight slot corruptions rejected before MMIO or DMA");
}
