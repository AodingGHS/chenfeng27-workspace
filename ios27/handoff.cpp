#include <stdint.h>
#include <stddef.h>
#ifdef HOST_TEST
// Types for unrelated Mach function declarations on Linux only.
using boolean_t=int;
using vm_offset_t=uintptr_t;
#endif
#include <pexpert/arm64/boot.h>
#include "BootArgs.h"
#include "../chenfeng-m1/NativeUfs/ChenfengMap.h"

#define CHECK(a,b) static_assert(offsetof(DARWIN_BOOT_ARGS,a)==offsetof(boot_args,b) && sizeof(DARWIN_BOOT_ARGS::a)==sizeof(boot_args::b), #a)
CHECK(Revision,Revision);
CHECK(Version,Version);
CHECK(VirtualBase,virtBase);
CHECK(PhysicalBase,physBase);
CHECK(MemorySize,memSize);
CHECK(TopOfKernelData,topOfKernelData);
CHECK(Video,Video);
CHECK(MachineType,machineType);
CHECK(DeviceTree,deviceTreeP);
CHECK(DeviceTreeLength,deviceTreeLength);
CHECK(CommandLine,CommandLine);
CHECK(BootFlags,bootFlags);
CHECK(MemorySizeActual,memSizeActual);
static_assert(sizeof(boot_args)==sizeof(DARWIN_BOOT_ARGS), "boot args size");
#define VIDEO(n,f) static_assert(offsetof(Boot_Video,f)==8*n && sizeof(Boot_Video::f)==8,#f)
VIDEO(0,v_baseAddr);
VIDEO(1,v_display);
VIDEO(2,v_rowBytes);
VIDEO(3,v_width);
VIDEO(4,v_height);
VIDEO(5,v_depth);

// Accept only a caller-supplied mapping size. Never dereference a physical address.
extern "C" bool cf27VideoFits(const Boot_Video *v, uint64_t mapped) {
    if (!v || !v->v_display || !v->v_baseAddr || (v->v_baseAddr&3) ||
        v->v_depth!=32 || !v->v_width || !v->v_height ||
        (v->v_rowBytes&3) || v->v_width>v->v_rowBytes/4) return false;
    return v->v_height<=mapped/v->v_rowBytes && v->v_baseAddr<=UINT64_MAX-mapped;
}

extern "C" const char *cf27Describe(const void *map, unsigned length, uint64_t address, CfRange *result) {
    if (!result) return "null output";
    *result={};
    CfRange range{};
    const char *error=cfLookup(map,length,address,range);
    if (!error) *result=range;
    return error;
}
#ifdef HOST_TEST
#include <cassert>
#include <cstdio>
#include <cstring>
int main() {
    Boot_Video v{0xe3940000,1,4944,1236,2750,32};
    constexpr uint64_t size=4944ULL*2750;
    assert(cf27VideoFits(&v,size));
    assert(!cf27VideoFits(&v,size-1));
    v.v_rowBytes=0; assert(!cf27VideoFits(&v,size));
    v.v_rowBytes=4944; v.v_height=UINT64_MAX; assert(!cf27VideoFits(&v,size));
    v.v_height=2750; v.v_baseAddr=UINT64_MAX-3; assert(!cf27VideoFits(&v,size));
    unsigned char bytes[16+512*24+4]{};
    auto map=bytes+4;
    uint32_t hdr[]={0x4d554643,1,1,24};
    CfRange r{0xc22f1000,0x4000,4,0},out{};
    memcpy(map,hdr,16); memcpy(map+16,&r,24);
    assert(!cf27Describe(map,sizeof(bytes)-4,r.start,&out) && out.type==4 && out.bytes==0x4000 && out.start==r.start);
    assert(cf27Describe(map,sizeof(bytes)-4,r.start+r.bytes,&out) && !out.start);
    hdr[2]=2; memcpy(map,hdr,16); memcpy(map+40,&r,24);
    assert(cf27Describe(map,sizeof(bytes)-4,r.start,&out) && !out.start);
    puts("PASS video bounds + CFUM fixture and ambiguous-result clearing");
}
#endif
