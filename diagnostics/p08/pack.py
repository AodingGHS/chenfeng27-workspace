from pathlib import Path
import hashlib,json,struct,subprocess as sp,sys,tempfile
if not __debug__: raise SystemExit('assertions required')
O=Path(__file__).resolve().parent
W=O.parents[1]
home=Path.home()
sys.path.insert(0,str(home/'UniXNU-fork/scripts'))
from unixnu import ramdisk,vendor_boot as vb
root=home/'mu-silicium/Mu_Basecore'
old=W/'out/firstboot/ramdisk2.img'
base=W/'out/vendor_boot-chenfeng27-firstboot-stockbase.img'
stock=Path(sys.argv[2])
mu=W/'out/Mu-chenfeng-p06c-volumes.img'
dest=Path(sys.argv[3])
if dest.exists(): raise SystemExit('Choose a new output path')
replay=Path(sys.argv[1]).resolve()
def sha(b):return hashlib.sha256(b).hexdigest()
def digest(p):return sha(p.read_bytes())
inputs={old:'33c552244791be6d279cb9498546f515b7feba2bcc4c6ba37715668db1835940',
base:'6468f13804c0e6fb673f5f7a55024ac77bb697793f3d28a0b8678294244616c6',
stock:'0bf4a80a28ee09168bcc5b99d56c07d0372dd6e2a1167b55f88a4950acecfdab',
mu:'a87766e458a1c28f4e5d34161a9ae05947600128988eaff78c3ab6766b5e5d5a'}
def check():
    for p,h in inputs.items():assert digest(p)==h,p
check()
parts=vb.parse(stock.read_bytes())
prior=vb.parse(base.read_bytes())
assert vb.pack(parts,prior['ramdisk'])[0]==base.read_bytes()
print('stockbase reproduced byte for byte')
def extract(src,d):
    d.mkdir()
    sp.run(['mcopy','-si',src,'::/EFI',d],check=True)
    return {str(x.relative_to(d)):digest(x) for x in d.rglob('*') if x.is_file()}
def verify(image,d):
    data=image.read_bytes()
    v=vb.parse(data)
    for key in ('dtb','bootconfig','vbmeta','ramdisk_address','partition_bytes','table_count','table_entry'):
        assert v[key]==parts[key],key
    assert v['header'][:24]+v['header'][28:]==parts['header'][:24]+parts['header'][28:]
    ram=v['ramdisk']
    assert vb.pack(parts,ram)[0]==data
    assert len(ram)<32*1024**2
    assert struct.unpack_from('<8sQII',ram)==(b'UNXNFAT1',96<<20,1<<20,96)
    end=24+96*8
    for i in range(96):
        off,n=struct.unpack_from('<II',ram,24+i*8)
        assert off>=end and n>=8 and off+n<=len(ram)
        end=off+n
    print('packed',len(ram),'previous',len(prior['ramdisk']),'end',end)
    (d/'final.ram').write_bytes(ram)
    dec=d/'decoded.fat'
    sp.run([replay,d/'final.ram',dec,d/'test.fat'],check=True)
    assert dec.read_bytes()==(d/'test.fat').read_bytes()
    ramdisk.decode(d/'final.ram',d/'second.fat',root)
    assert digest(d/'second.fat')==digest(dec)
    sp.run(['fsck.fat','-n',dec],check=True)
    assert extract(dec,d/'readback')==files
    return dict(packed_sha=sha(ram),fat_sha=digest(dec),payload=files,sha256=sha(data),size=len(data),inputs={p.name:h for p,h in inputs.items()},replay_sha=digest(replay))
with tempfile.TemporaryDirectory() as tmp:
    d=Path(tmp)
    files=extract(old,d/'src')
    assert len(files)==4 and files['EFI/UniXNU/unixnu.toml'].startswith('e7bb96c7')
    fat=d/'test.fat'
    with fat.open('xb') as f:f.truncate(96<<20)
    sp.run(['mkfs.fat','-F','32','-s','2','-n','UNIXNU',fat],check=True)
    sp.run(['mcopy','-si',fat,d/'src/EFI','::/'],check=True)
    b=fat.read_bytes()[:512]
    u=lambda a,n=2:int.from_bytes(b[a:a+n],'little')
    clusters=(u(32,4)-u(14)-u(16,1)*u(36,4))//b[13]
    assert u(11)==512 and b[13]==2 and u(17)==u(22)==0 and clusters>=65525
    print('FAT32 clusters',clusters)
    ramdisk.encode(fat,d/'packed',root)
    data,report=vb.pack(parts,(d/'packed').read_bytes())
    candidate=d/'vendor.img'
    candidate.write_bytes(data)
    report.update(verify(candidate,d),clusters=clusters)
    check()
    if not dest.exists():
        with dest.open('xb') as f:f.write(data)
    assert digest(dest)==report['sha256']
    dest.with_suffix('.img.json').write_text(json.dumps(report,indent=2)+'\n')
    print('PASS',dest,report['sha256'])
