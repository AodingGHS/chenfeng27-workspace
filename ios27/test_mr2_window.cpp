// Host-only partial map. No firmware calls. Input: homogeneous MR2 rows in address order.
#include <cassert>
#include <cstdint>
#include <cstdio>
#include <cstring>
#include <iostream>
#include <vector>
using UINT8=uint8_t; using UINT32=uint32_t; using UINT64=uint64_t; using UINTN=size_t;
#define BOOLEAN bool
#define STATIC static
#define VOID void
#define CONST const
#define TRUE true
#define FALSE false
#define MAX_UINT64 UINT64_MAX
#define EFI_PAGE_SIZE 4096ULL
enum { EfiReservedMemoryType, EfiLoaderCode, EfiLoaderData, EfiBootServicesCode,
       EfiBootServicesData, EfiRuntimeServicesCode, EfiRuntimeServicesData, EfiConventionalMemory };
struct EFI_MEMORY_DESCRIPTOR {
  UINT32 Type, pad;
  UINT64 PhysicalStart, VirtualStart, NumberOfPages, Attribute, padding;
};
static_assert(sizeof(EFI_MEMORY_DESCRIPTOR)==48);
static UINT64 ReadUnaligned64(const UINT64 *p) { UINT64 n; memcpy(&n,p,8); return n; }
static void WriteUnaligned64(UINT64 *p,UINT64 n) { memcpy(p,&n,8); }
#include "../chenfeng-handoff/DarwinBootPkg/Driver/MemoryWindow.h"

int main() {
  std::vector<EFI_MEMORY_DESCRIPTOR> map;
  std::vector<DARWIN_PHYS_RANGE> gaps;
  UINT64 start,end,base=0,size=0,last=0;
  UINT32 type,id;
  UINTN llcc=SIZE_MAX;
  while (std::cin >> id >> start >> end >> type) {
    assert(start>=last && end>start && !(start%4096) && !(end%4096));
    last=end;
    if (id<=9) gaps.push_back({start,end-start});
    if (id==14) { base=start; size=end-start; }
    if (id==9) llcc=map.size();
    if (type!=99) map.push_back({type,0,start,0,(end-start)/4096,0,0});
  }
  constexpr UINT64 MiB=1ULL<<20, block=2*MiB;
  assert(gaps.size()==9 && map.size()==12 && size==8192*MiB);
  const auto stride=sizeof(map[0]), length=map.size()*stride;
  UINT64 low,high,usable,excluded;
  auto dyn=DarwinDynamicHighWindowSize(map.data(),length,stride,block,256*MiB,
                                       16384*MiB,size,&low,&high,&usable);
  assert(low==base && high==base+size && usable==size && dyn==size+block);
  UINT8 table[16*32]={};
  auto count=DarwinWindowExclusions(map.data(),length,stride,base,size,table,32,&excluded);
  assert(!count && !excluded && DARWIN_WINDOW_RESERVE(size)==128*MiB);
  // Synthetic head size and inferred historical offset. Actual descriptor edges are unknown.
  auto candidate=DarwinWindowStart(map.data(),length,stride,block,base%block,
                                  256*MiB,size,MAX_UINT64,0,&usable);
  assert(candidate==base+block && usable==size-block);
  count=DarwinWindowExclusions(map.data(),length,stride,candidate,size,table,32,&excluded);
  assert(count==1 && excluded==block && DarwinRangeBase(table,0)==high);
  printf("synthetic high span: auto=%llu MiB, shifted fixed-size window tail=%llu MiB\n",
         (unsigned long long)(dyn/MiB),(unsigned long long)(excluded/MiB));
  auto outside=[&](bool bs, UINTN cap, UINTN n, UINT64 expectedKiB) {
    UINT64 bytes;
    auto used=DarwinOutsideRangesEx(map.data(),length,stride,base,size,
               bs?4096:65536,bs?4096:MiB,bs,gaps.data(),n,table,cap,&bytes);
    assert(bytes==expectedKiB*1024 && used<=cap);
    UINT64 sum=0;
    for(UINTN i=0;i<used;i++) {
      UINT64 a=DarwinRangeBase(table,i), b=a+DarwinRangeSize(table,i);
      assert(a<b && b<=base);
      for(UINTN j=0;j<n;j++) assert(b<=gaps[j].Base || a>=gaps[j].Base+gaps[j].Size);
      sum+=b-a;
    }
    assert(sum==bytes);
    printf("bs=%d capacity=%zu exclusions=%zu entries=%zu outside=%llu KiB\n",
           bs,cap,n,used,(unsigned long long)(bytes/1024));
  };
  outside(false,32,0,255488);
  outside(false,1,0,144*1024);
  outside(true,32,0,255488+4096);
  outside(false,32,9,0);
  outside(true,32,9,4096);
  gaps.push_back({0xa7000000,4*MiB});
  outside(true,32,10,0);
  // Non-reserved neighbors must survive. A partial map alone cannot test this.
  assert(map.at(llcc).PhysicalStart==0xff800000);
  map.at(llcc).NumberOfPages+=2*MiB/4096;
  outside(false,32,10,2048);
  assert(DarwinRangeBase(table,0)==0xffb80000);
}
