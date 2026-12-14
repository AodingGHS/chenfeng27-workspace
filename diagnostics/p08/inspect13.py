import sys
if not __debug__: raise SystemExit('assertions required')

import hashlib,json,struct,tempfile,subprocess as sp
from pathlib import Path
O=Path(__file__).resolve().parent
W=O.parents[1]
meta=json.loads((O/'p07.json').read_text())
sha=lambda b:hashlib.sha256(b).hexdigest()
img=(W/'out/vendor_boot-chenfeng-p07-fat96.img').read_bytes()
assert sha(img)==meta['sha256']
page=struct.unpack_from('<I',img,12)[0]
size=struct.unpack_from('<I',img,24)[0]
packed=img[page:page+size]
assert sha(packed)==meta['packed_sha']
def walk(pos,path,depth=0):
    assert depth<64
    n,c=struct.unpack_from('<II',adt,pos);pos+=8
    props={}
    for _ in range(n):
        key=adt[pos:pos+32].split(b'\0')[0].decode()
        length=struct.unpack_from('<I',adt,pos+32)[0]&0xffffff
        pos+=36
        assert pos+length<=len(adt) and key not in props
        props[key]=adt[pos:pos+length];pos+=(length+3)&~3
    path=path+'/'+props.get('name',b'').rstrip(b'\0').decode() if depth else ''
    if path=='/chosen/memory-map':
        print(path,sorted(props))
        maps.append(props)
    for _ in range(c):pos=walk(pos,path,depth+1)
    return pos
with tempfile.TemporaryDirectory() as tmp:
    p=Path(tmp)
    (p/'ram').write_bytes(packed)
    result=sp.run([Path(sys.argv[1]).resolve()/'host_replay',p/'ram',p/'fat'],capture_output=True,check=True)
    assert sha((p/'fat').read_bytes())==meta['fat_sha']
    print('verified P07 image, packed payload and FAT',sha(img))
    sp.run(['mcopy','-si',p/'fat','::/EFI',p],check=True)
    for name,h in meta['payload'].items(): assert sha((p/name).read_bytes())==h
    adt=(p/'EFI/UniXNU/kernel.macho.adt').read_bytes()
    maps=[]
    assert walk(0,'')==len(adt) and len(maps)==1
    tc=p/'EFI/UniXNU/kernel.macho.trustcache'
    data=tc.read_bytes()
    print('TC bytes',len(data),'header',data[:25].hex(),'count as bundle',int.from_bytes(data[:4],'little'))
    print('source matches StaticTrustCache:',data==(W/'ios27/inputs/24A446/d93ap/StaticTrustCache').read_bytes())
    s=(Path(sys.argv[1]).resolve()/'drivers/DarwinBoot/DarwinBootPkg/Driver/DarwinBoot.c').read_text()
    a=s.index('ValidTrustCaches (CONST')
    code=s[a:s.index('\n}',a)+2]
    (p/'check.c').write_text('''#include <stdint.h>
#include <stdio.h>
#include <string.h>
typedef uint8_t UINT8;
typedef size_t UINTN;
#define CONST const
#define TRUE 1
#define FALSE 0
#define CompareMem memcmp
static uint32_t U32(const UINT8 *p){uint32_t n; memcpy(&n,p,4);return n;}
int '''+code+'''
int main(){static UINT8 buf[16777216];size_t n=fread(buf,1,sizeof buf,stdin);return ValidTrustCaches(buf,n)?0:1;}
''')
    sp.run(['gcc','-Wall',p/'check.c','-o',p/'check'],check=True)
    valid=sp.run([p/'check'],input=data).returncode
    assert valid==1 and 'TrustCache' not in maps[0]
    print('TrustCacheOffset == MAX_UINTN; separate ValidTrustCaches(raw file) == FALSE')
    print('If file read succeeds: DarwinBoot.c:1108 short-circuit -> EFI_COMPROMISED_DATA')
