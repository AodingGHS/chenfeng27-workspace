#include <cassert>
#include <cstdint>
#include <cstdio>
#include <cstring>
#define MR_HOST
#define CONST const
#define STATIC static
#define TRUE true
#define FALSE false
#define MAX_UINT64 UINT64_MAX
#define EFI_MEMORY_RUNTIME (UINT64_C(1)<<63)
#define MAX(a,b) ((a)>(b)?(a):(b))
#define MIN(a,b) ((a)<(b)?(a):(b))
#define CopyMem memcpy
#define ZeroMem(d,n) memset((d),0,(n))
using UINT64=uint64_t;
using UINT32=uint32_t;
using UINT8=uint8_t;
using UINTN=size_t;
using BOOLEAN=bool;
constexpr UINT32 EfiConventionalMemory=7;
struct EFI_MEMORY_DESCRIPTOR {
  UINT32 Type, pad;
  UINT64 PhysicalStart, VirtualStart, NumberOfPages, Attribute;
};
#include "MemoryReview.inc"
#include "MemoryEdges.inc"

int main() {
  struct Padded { EFI_MEMORY_DESCRIPTOR d; UINT64 extra; };
  MR_COUNTS results[MR_COUNT];
  Padded map[] = {
    {{4,0,0xc22f1000,0,4,0},0},
    {{7,0,0x82600000,0,256,0},0},
    {{0,0,0x825f0000,0,16,EFI_MEMORY_RUNTIME},0},
    {{7,0,0x8c007c000,0,0x200000,0},0},
    {{4,0,0xa7000000,0,1024,0},0}
  };
  auto check = [&](size_t n) {
    return MrInspect((const UINT8*)map,n,sizeof(Padded),results);
  };
  assert(check(sizeof map));
  assert(results[0].Covered==65536 && results[0].Runtime==65536 && !results[0].Conventional);
  assert(results[1].Conventional==1048576 && results[1].Types==128);
  assert(!results[2].Covered);
  assert(results[9].Covered==4194304 && results[9].Types==16);
  assert(results[12].Covered==16384 && results[12].Types==16);
  assert(results[13].Conventional==UINT64_C(0x200000000));
  MR_EDGE rows[EDGE_MAX];
  constexpr UINT64 lo=0x8c007c000ULL, hi=0xac007c000ULL;
  Padded edges[22]={};
  auto scan=[&](size_t n) {
    const UINT8 *p=(const UINT8*)edges;
    assert(MrInspect(p,n*sizeof(Padded),sizeof(Padded),results));
    return MrEdges(p,n*sizeof(Padded),sizeof(Padded),rows);
  };
  edges[0].d={7,0,lo-4096,0,1,0};
  edges[1].d={7,0,hi,0,1,0};
  assert(scan(2)==0);
  edges[0].d={7,0,hi-4096,0,3,0};
  edges[1].d={4,0,lo-8192,0,3,EFI_MEMORY_RUNTIME};
  assert(scan(2)==2 && rows[0].Start==lo-8192 && rows[0].Rt && rows[0].Type==4);
  assert(rows[1].End==hi+8192 && results[13].Covered==8192 && results[13].Runtime==4096);
  for(UINTN i=0;i<22;++i) edges[i].d={7,0,lo+4096*(21-i),0,1,0};
  assert(scan(17)==17 && rows[0].Start==lo+4096*5 && rows[16].Start==lo+4096*21);
  assert(scan(22)==22 && rows[16].Start==lo+4096*21);
  for(UINTN i=0;i<16;++i) assert(rows[i].Start==lo+4096*i);
  puts("MR3 PASS: raw edges, disjoint endpoints, holes, RT, reverse order, 17 and 22 hits");
  assert(!check(sizeof map-1) && !check(0));
  map[0].d.PhysicalStart = 0x82601000;
  assert(!check(sizeof map));
  map[0].d.PhysicalStart = 0x82600001;
  assert(!check(sizeof map));
  map[0].d.PhysicalStart = UINT64_MAX-4095;
  assert(!check(sizeof map));
  map[0].d.NumberOfPages = 0;
  assert(!check(sizeof map));
  if (MR_VISIBLE == 17) {
    map[0].d = {7,0,0xd3a00000,0,0x2b00,0};
    assert(check(sizeof map));
    assert(results[14].Conventional==43*1048576);
    assert(results[15].Conventional==18*1048576);
    assert(results[16].Conventional==25*1048576);
    puts("MR2 PASS: 43 MiB Demura and 18 + 25 MiB Android overlap");
  }
  puts("PASS: padded EFI descriptors, type and runtime counts, adjacency, 64-bit span, rejection tests");
}
