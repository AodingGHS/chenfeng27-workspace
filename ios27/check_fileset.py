"""Compare fileset identifiers only. No ABI or loadability claims."""
import hashlib, json, plistlib, struct, tomllib
from pathlib import Path
from prepare_profile import root, target

def entries(data):
    if len(data) < 32:
        raise ValueError("Truncated Mach-O header")
    magic, cpu, sub, kind, count, size = struct.unpack_from("<6I",data)
    if (magic,cpu,sub & 0xffffff,kind)!=(0xfeedfacf,0x100000c,2,12):
        raise ValueError("Unexpected Mach-O")
    at, end = 32, 32+size
    if end>len(data): raise ValueError("Truncated header")
    ids = set()
    for _ in range(count):
        if at + 8 > end: raise ValueError("Truncated command")
        cmd,n = struct.unpack_from("<II",data,at)
        if n<8 or (n & 7) or at+n>end: raise ValueError("Bad command")
        if cmd==0x80000035:
            # LC_FILESET_ENTRY fixed header is 32 bytes before the lc_str identifier.
            if n < 32: raise ValueError("Truncated fileset entry")
            pos, = struct.unpack_from("<I",data,at+24)
            if not 32<=pos<n: raise ValueError("Bad identifier offset")
            stop = data.find(b"\0", at+pos, at+n)
            if stop < 0: raise ValueError("Unterminated identifier")
            try:
                ident = data[at+pos:stop].decode("utf-8")
            except UnicodeDecodeError as error:
                raise ValueError("Bad identifier encoding") from error
            if not ident: raise ValueError("Empty identifier")
            if ident in ids: raise ValueError("Duplicate fileset identifier: " + ident)
            ids.add(ident)
        at+=n
    if at!=end or "com.apple.kernel" not in ids: raise ValueError("Incomplete fileset")
    return ids

def metadata(data, names):
    marker=data.index(b"<key>_PrelinkInfoDictionary</key>")
    start=data.rindex(b"<plist",0,marker)
    end=data.index(b"</plist>",marker)+8
    rows=plistlib.loads(data[start:end])["_PrelinkInfoDictionary"]
    return {r["CFBundleIdentifier"]:dict(path=r.get("_PrelinkBundlePath"),
            executable=r.get("CFBundleExecutable")) for r in rows if r.get("CFBundleIdentifier") in names}

if __name__=="__main__":
    ref=tomllib.loads((root/"target.toml").read_text())["reference"]["profile"]
    profile=Path.home()/"UniXNU"/"profiles/os"/ref/"profile.toml"
    roots=set(tomllib.loads(profile.read_text())["kernel"]["prelink"]["roots"])
    data=(root/"inputs"/target["build"]/target["device_class"]/"kernelcache.decompressed").read_bytes()
    pin=tomllib.loads((root/"iphone-inputs.toml").read_text())["kernel"]["prelink"]["kernelcache_sha256"]
    if hashlib.sha256(data).hexdigest()!=pin: raise ValueError("Pin mismatch")
    ids=entries(data)
    report=dict(reference=ref,kernelcache_sha256=pin,fileset_count=len(ids),root_count=len(roots),
                without_fileset_entry=sorted(roots-ids),metadata=metadata(data,roots-ids),present=sorted(roots&ids))
    (root/"fileset-report.json").write_text(json.dumps(report,indent=2)+"\n")
    print(len(ids),len(roots),sorted(roots-ids))
