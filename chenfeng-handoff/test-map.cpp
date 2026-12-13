#include <cassert>
#include <cstdint>
#include <cstdio>
#include <cstring>
#define STATIC static
#define CONST const
#define VOID void
#define MAX_UINT64 UINT64_MAX
using UINT8=uint8_t; using UINT32=uint32_t; using UINT64=uint64_t; using UINTN=size_t;
struct EFI_MEMORY_DESCRIPTOR { UINT32 Type, pad; UINT64 PhysicalStart, VirtualStart, NumberOfPages, Attribute; };
#define CopyMem memcpy
#define ZeroMem(d,n) memset(d,0,n)
static void WriteUnaligned32(void *p,uint32_t v) { memcpy(p,&v,4); }
static void WriteUnaligned64(void *p,uint64_t v) { memcpy(p,&v,8); }
#include "DarwinBootPkg/Driver/ChenfengMap.h"
#include "../chenfeng-m1/NativeUfs/ChenfengMap.h"
int main(){
  struct Padded { EFI_MEMORY_DESCRIPTOR d; uint64_t pad; } map[513]={};
  uint8_t raw[CF_MAP_BYTES+4]={};
  auto out=raw+4;
  CfRange r{};
  auto match=[&](uint64_t a){return cfLookup(out,CF_MAP_BYTES,a,r)==nullptr;};
  auto write=[&](size_t n){ChenfengSnapshot(out,map,n*sizeof(Padded),sizeof(Padded));};
  map[0].d={7,0,0xa8000000,0,0x1ba00,0};
  map[1].d={2,0,0x800000000ULL,0,10,0};
  assert(!match(0xc22f1000));
  // CFUM boot 1: replay the photographed EFI range, not an ownership claim.
  map[0].d={4,0,0xc22f1000,0,4,0};
  write(1);
  assert(match(0xc22f1000) && r.type==4 && r.start==0xc22f1000 && r.bytes==0x4000);
  assert(match(0xc22f4000) && !match(0xc22f5000) && !match(0x8c22f1000ULL));
  puts("PASS CFUM boot 1: EFI type 4, 16 KiB, exact boundaries");
  map[0].d={7,0,0xa8000000,0,0x1ba00,0};
  write(2);
  assert(match(0xc22f1000) && r.type==7 && r.start==0xa8000000 && r.bytes==0x1ba00000);
  assert(match(0xc39ff000) && !match(0xc3a00000) && !match(0xc22f1001));
  assert(!match(0x8c22f1000ULL) && !match(0));
  map[1].d.PhysicalStart=0xc22f1000;
  write(2); assert(!match(0xc22f1000));
  map[0].d.NumberOfPages=0;
  write(2); assert(match(0xc22f1000) && r.type==2);
  out[4]=2; assert(!match(0xc22f1000));
  write(2); assert(cfLookup(out,16,0xc22f1000,r));
  ChenfengSnapshot(out,map,1,0); assert(!match(0xc22f1000));
  for(unsigned i=0;i<513;++i) map[i].d={7,0,4096ULL*(i+1),0,1,0};
  write(512); assert(match(4096));
  write(513); assert(!match(4096));
  map[0].d.NumberOfPages=UINT64_MAX; write(1); assert(!match(4096));
  puts("PASS CFUM producer/consumer: padded map, unaligned ADT, range, overlap, retry, version, capacity and overflow");
}
