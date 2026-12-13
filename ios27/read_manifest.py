import io, json, pathlib, plistlib, subprocess, tomllib, zipfile
root=pathlib.Path(__file__).resolve().parent
target=tomllib.loads((root/'target.toml').read_text())['target']
class Ranges(io.RawIOBase):
    pos=0
    def __init__(self): self.cache={}
    def seekable(self): return True
    def tell(self): return self.pos
    def seek(self,offset,whence=0):
        self.pos=[0,self.pos,target['bytes']][whence]+offset
        if self.pos<0: raise OSError()
        return self.pos
    def read(self,n=-1):
        end=target['bytes']
        if n>=0: end=min(end,self.pos+n)
        if end<=self.pos: return b''
        if end-self.pos>32*1024**2: raise ValueError("unexpected read")
        for (a,b),data in self.cache.items():
            if a<=self.pos and b>=end: break
        else:
            a=max(0,self.pos-65536)
            b=min(target['bytes'],end+524288)
            data=subprocess.check_output(['curl','-fsS','--retry','2','--max-time','40','--max-filesize',str(b-a),'-r',f'{a}-{b-1}',target['url']])
            if len(data)!=b-a: raise ValueError("wrong range length")
            self.cache[a,b]=data
        start=self.pos
        self.pos=end
        return data[start-a:end-a]
if __name__ == "__main__":
    with zipfile.ZipFile(Ranges()) as z:
        if z.getinfo('BuildManifest.plist').file_size>64*1024**2: raise ValueError('manifest too large')
        raw=z.read('BuildManifest.plist')
        m=plistlib.loads(raw)
        if (m['ProductVersion'],m['ProductBuildVersion'])!=(target['version'],target['build']) or target['product'] not in m['SupportedProductTypes']:
            raise ValueError('wrong IPSW')
        rows=[]
        for i in m['BuildIdentities']:
            if i['Info'].get('RestoreBehavior')!='Erase': continue
            paths={k:v['Info']['Path'] for k,v in i['Manifest'].items() if k in ('KernelCache','DeviceTree','OS','StaticTrustCache','Cryptex1,SystemOS','Cryptex1,SystemTrustCache') and 'Path' in v['Info']}
            for p in paths.values(): z.getinfo(p)
            rows.append(dict(device_class=i['Info']['DeviceClass'],chip_id=i['ApChipID'],board_id=i['ApBoardID'],variant=i['Info']['Variant'],paths=paths))
        selected, = (r for r in rows if r['variant']==target['variant']
                     and r['device_class']==target['device_class']
                     and int(r['chip_id'],0)==target['chip_id'] and int(r['board_id'],0)==target['board_id'])
        if len(selected['paths'])!=6: raise ValueError('missing system components')
        (root/'selected.json').write_text(json.dumps(selected,indent=2))
        (root/'BuildManifest.plist').write_bytes(raw)
        (root/'identities.json').write_text(json.dumps(rows,indent=2))
        print(m['SupportedProductTypes'],m['ProductVersion'],m['ProductBuildVersion'],len(rows),selected)
