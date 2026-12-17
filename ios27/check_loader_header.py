"""Reference and historical controls only. No payload packaging or device operations."""
import hashlib
import json
from pathlib import Path
import re
import struct
import subprocess
import tempfile
import tomllib
from check_mr3 import measure_mr3
from check_fileset import entries
from check_adt_memory import chosen

ROOT = Path(__file__).resolve().parents[1]
IOS = ROOT/"ios27"
DEST = ROOT/"build-logs/sm8635/ios-27.0.1-24A446"
DRIVER = ROOT/"chenfeng-handoff/DarwinBootPkg/Driver/DarwinBoot.c"


def member_info(data):
    if len(data) < 32:
        raise ValueError("truncated Mach-O header")

    def commands(header):
        if header < 0 or header + 32 > len(data):
            raise ValueError("truncated Mach-O header")
        count,length = struct.unpack_from("<II",data,header+16)
        at = header+32
        stop = at+length
        if length > len(data) - at:
            raise ValueError("invalid command area")
        for _ in range(count):
            if at+8>stop:
                raise ValueError("truncated command")
            cmd,n = struct.unpack_from("<II",data,at)
            if n<8 or (n & 7) or at+n>stop:
                raise ValueError("invalid command size")
            yield cmd,data[at:at+n]
            at+=n
        if at!=stop:
            raise ValueError("command count mismatch")

    def fileset_name(buf):
        if len(buf) < 32:
            raise ValueError("truncated fileset entry")
        pos, = struct.unpack_from("<I",buf,24)
        if not 32 <= pos < len(buf):
            raise ValueError("bad fileset identifier offset")
        stop = buf.find(b"\0", pos)
        if stop < 0:
            raise ValueError("unterminated fileset identifier")
        try:
            ident = buf[pos:stop].decode("utf-8")
        except UnicodeDecodeError as error:
            raise ValueError("bad fileset identifier encoding") from error
        if not ident:
            raise ValueError("empty fileset identifier")
        return ident

    kernel_headers = []
    seen_ids = set()
    for cmd,buf in commands(0):
        if cmd==0x80000035:
            ident = fileset_name(buf)
            if ident in seen_ids:
                raise ValueError("duplicate fileset identifier: " + ident)
            seen_ids.add(ident)
            if ident == "com.apple.kernel":
                kernel_headers.append(struct.unpack_from("<Q",buf,16)[0])
    if len(kernel_headers) != 1:
        raise ValueError("missing or duplicate com.apple.kernel member")
    header = kernel_headers[0]
    member = list(commands(header))
    entries = []
    for cmd,buf in member:
        if cmd==5:
            if len(buf) != 288:
                raise ValueError("invalid LC_UNIXTHREAD size")
            if struct.unpack_from("<II",buf,8) != (6,68):
                raise ValueError("unexpected LC_UNIXTHREAD flavor")
            entries.append(struct.unpack_from("<Q",buf,272)[0])
    if len(entries) != 1:
        raise ValueError("missing or duplicate LC_UNIXTHREAD")
    entry = entries[0]
    exec_ranges = []
    for cmd,buf in member:
        if cmd==25:
            if len(buf) < 72:
                raise ValueError("truncated segment command")
            if struct.unpack_from("<I",buf,60)[0]&4:
                va,_,_,n=struct.unpack_from("<QQQQ",buf,24)
                if n:
                    exec_ranges.append((va,va+n))
    return header,entry,exec_ranges


def compile_host(folder):
    src = DRIVER.read_text()
    def cut(first, last):
        begin = src.index(first)
        return '#line %d "DarwinBoot.c"\n' % (src.count("\n",0,begin)+1) + src[begin:src.index(last,begin)]
    code = (cut("#define WINDOW_SIZE","STATIC EFI_HANDLE")+
            cut("STATIC UINT32 U32","STATIC\nEFI_STATUS\nReadBootVideo")+
            cut("STATIC\nEFI_STATUS\nParseKernelHeader","STATIC\nBOOLEAN\nAdtNode")+
            cut("STATIC\nVOID\nPlaceImage","// The table for free memory outside"))
    (folder/"Extracted.inc").write_text(code)
    exe = folder/"read-header"
    subprocess.run(["g++","-std=c++17","-Wall","-Wextra","-Werror","-fsanitize=undefined",
                    "-fno-sanitize-recover=all","-I",folder,IOS/"loader_header_host.cpp","-o",exe],check=True)
    return exe


def inspect(exe,path,mr,tree_size=0,pin=None):
    data = path.read_bytes()
    digest = hashlib.sha256(data).hexdigest()
    if pin is not None:
        if digest != pin:
            raise ValueError("unrecognized stock input")
        entries(data)
    marker = re.search(rb"Darwin Kernel Version ([0-9.]+):[^\0]{0,240}",data)
    if not marker:
        raise ValueError("no version marker")
    result = dict(path=str(path.relative_to(ROOT)),sha256=digest,bytes=len(data),
                  banner=marker.group().decode(),darwin=marker[1].decode(),
                  mach_type=struct.unpack_from("<I",data,12)[0],tree_bytes=tree_size)
    start = int(mr["descriptor_start"],16)
    fields = subprocess.check_output([exe,path,str(start),str(tree_size)],text=True).split()
    if fields[0]=="rejected":
        line = int(fields[1])
        result.update(parser_accepted=False,stage=fields[2],rejection_line=line,
                      condition=DRIVER.read_text().splitlines()[line-1].strip())
        if fields[2]=="fileset":
            va,end,entry = map(int,fields[3:])
            header,pc,segments = member_info(data)
            reason = int(subprocess.check_output([exe,path,"0","0",str(header)]))
            result.update(root_virtual_base=hex(va),root_virtual_entry=hex(entry),
                          root_span=end-va,root_offset=hex(va%(2<<20)),
                          member_header=hex(header),member_virtual_entry=hex(pc),
                          entries_match=entry==pc,member_rejection_line=reason or None,
                          member_entry_executable=any(a<=pc<b for a,b in segments))
        return result
    va,end,entry,count,pa,args,tree,used = map(int,fields)
    offset = va % (2<<20)
    window = mr["window_bytes"]
    if not (start+offset==pa and pa+window<=int(mr["descriptor_end_exclusive"],16)
            and va<=entry<end and pa+end-va<=args and tree==args+4096
            and tree+tree_size<=pa+used<=pa+window-(2<<20)):
        raise ValueError("address or layout mismatch")
    return dict(result,parser_accepted=True,segments=count,virtual_base=hex(va),
                virtual_entry=hex(entry),offset=hex(offset),span=end-va,start=hex(pa),
                entry_pa=hex(pa+entry-va),length=window,end_exclusive=hex(pa+window),
                args_pa=hex(args),tree_pa=hex(tree),used_without_optional_inputs=used)


def run():
    mr = measure_mr3()
    target = tomllib.loads((IOS/"iphone-inputs.toml").read_text())
    pin = target["kernel"]["prelink"]["kernelcache_sha256"]
    profile = tomllib.loads((ROOT/"device-repos/UniXNU-chenfeng27/profiles/os"/DEST.name/"profile.toml").read_text())["os"]
    with tempfile.TemporaryDirectory() as tmp:
        exe = compile_host(Path(tmp))
        stock = inspect(exe,IOS/"inputs/24A446/d93ap/kernelcache.decompressed",mr,pin=pin)
        old = []
        for p in ("build-logs/run/kernel.macho","out/kernel.macho"):
            tree = (ROOT/(p+".adt")).read_bytes()
            props = chosen(tree)
            record = inspect(exe,ROOT/p,mr,len(tree))
            record["adt"] = {key:hex(struct.unpack("<Q",props[key])[0]) for key in
                             ("dram-base","dram-size","darwinboot-memory-size")}
            record["adt_sha256"] = hashlib.sha256(tree).hexdigest()
            record["dram_base_matches_candidate"] = record["adt"]["dram-base"]==record.get("start")
            old.append(record)
    version = re.search(r"xnu-([0-9.]+)",stock["banner"])[1]
    return dict(stock_reference=stock,legacy_controls=old,stock_xnu=version,
                profile_xnu=profile["xnu_version"],profile_darwin=profile["darwin"],
                version_matches=version==profile["xnu_version"] and stock["darwin"]==profile["darwin"],
                driver_sha256=hashlib.sha256(DRIVER.read_bytes()).hexdigest(),
                target_port_verified=False,allocation_verified=False)


if __name__=="__main__":
    result = run()
    (DEST/"loader-header.json").write_text(json.dumps(result,indent=2)+"\n")
    print(result["stock_reference"])
