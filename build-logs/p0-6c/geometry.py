from pathlib import Path
import hashlib,subprocess as sp,tempfile
def probe(file):
    with open(file,'rb') as f: b=f.read(512)
    def u(i,n=2):return int.from_bytes(b[i:i+n],'little')
    assert u(22)==0 and u(17)==0 and u(11)==512 and u(36,4)>0
    first=u(14)+u(16,1)*u(36,4)
    count=(u(32,4)-first)//u(13,1)
    print(file.name,'sectors',u(32,4),'first',first,'spc',u(13,1),'clusters',count,'>=65525',count>=65525,flush=True)
    return count
src=Path('out/firstboot/ramdisk2.img')
assert hashlib.sha256(src.read_bytes()).hexdigest()=='33c552244791be6d279cb9498546f515b7feba2bcc4c6ba37715668db1835940'
assert probe(src)==22966
with tempfile.TemporaryDirectory() as tmp:
    d=Path(tmp)
    for s in (8,2):
        p=d/f'spc{s}.fat'
        with p.open('xb') as f:f.truncate(src.stat().st_size)
        sp.run(['mkfs.fat','-F','32','-s',str(s),'-n','UNIXNU',p],check=True)
        assert (probe(p)>=65525)==(s==2)
    for size in (src.stat().st_size,96*1024**2):
        target=d/f'test{size}.fat'
        with target.open('xb') as f:f.truncate(size)
        sp.run(['mkfs.fat','-F','32','-s','2','-n','UNIXNU',target],check=True)
        assert probe(target)>=65525
        if size==src.stat().st_size:continue
        for name,file in [('from',src),('to',target)]:
            folder=d/name
            folder.mkdir()
            if name=='to':sp.run(['mcopy','-si',target,str(d/'from/EFI'),'::/'],check=True)
            sp.run(['mcopy','-si',file,'::/EFI',folder],check=True)
            hashes={str(x.relative_to(folder)):hashlib.sha256(x.read_bytes()).hexdigest() for x in folder.rglob('*') if x.is_file()}
            if name=='from':original=hashes
            else:assert hashes==original and len(hashes)==4
        print('96 MiB verified',hashes)
        sp.run(['fsck.fat','-n',target],check=True)
