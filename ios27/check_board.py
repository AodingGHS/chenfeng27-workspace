"""Offline configuration smoke test. No fetch, build, packaging or device operations."""
import hashlib, json, os, shutil, subprocess, sys, tempfile, tomllib
from pathlib import Path
from prepare_profile import root, target, verify

repo=Path.home()/"UniXNU"
sys.path.insert(0,str(repo/"kits/XnuPrelink"))
from fileset_emit import Image, dependency_closure, prelink_info

def load(path):
    return tomllib.loads(path.read_text())

def main():
    folder=root/"inputs"/target["build"]/target["device_class"]
    verify(folder)
    spec=load(root/"target.toml")
    ref=repo/"profiles/os"/spec["reference"]["profile"]
    src=load(ref/"profile.toml")
    inputs=load(root/"iphone-inputs.toml")
    if any(target[k]!=v for k,v in inputs["ipsw"].items() if k!="fetch"):
        raise ValueError("Firmware mismatch")
    raw=(folder/"kernelcache.decompressed").read_bytes()
    if hashlib.sha256(raw).hexdigest()!=inputs["kernel"]["prelink"]["kernelcache_sha256"]:
        raise ValueError("Wrong kernel")
    roots=src["kernel"]["prelink"]["roots"]
    image=Image(raw)
    closure=dependency_closure(image,roots)
    hid="com.apple.iokit.IOHIDEventDriver"
    entry,=(e for e in prelink_info(image)[1]["_PrelinkInfoDictionary"] if e["CFBundleIdentifier"]==hid)
    if hid not in closure or not entry.get("IOKitPersonalities") or "CFBundleExecutable" in entry:
        raise ValueError("Unexpected HID metadata")
    print("Dependencies:",len(roots),len(closure),"HID personalities:",len(entry["IOKitPersonalities"]),flush=True)
    name="ios-"+target["version"]+"-"+target["build"]
    stage=root/"config-check"
    board=stage/"device"
    soc=stage/"socs/sm8635"
    profile=stage/"profiles/os"/name
    for d in (board/"configs",soc,profile/"configs"):
        d.mkdir(parents=True,exist_ok=True)
    (board/"board.toml").write_text(f"""schema_version = 2
[board]
name = "chenfeng"
soc = "SM8635"
kit = "chenfeng"
description = "Civi 4 Pro configuration test only"
soc_source = "sm8635"
os_profile = "{name}"
[kernel]
defconfig = "chenfeng_ios27_defconfig"
config_fragments = ["arch:configs/common.config", "os:configs/ios.config"]
""")
    (soc/"soc.toml").write_text('# Identity only. Hardware integration pending.\n[soc]\nname = "sm8635"\n')
    (board/"configs/chenfeng_ios27_defconfig").write_text("CONFIG_XNU_BUILD_ARCHIVES=y\nCONFIG_XNU_KERNEL_CHAINED_FIXUPS=y\n")
    shutil.copyfile(ref/"configs/ipados.config",profile/"configs/ios.config")
    fields=("arch","darwin","xnu_version","xnu_revision","driverkit_tag","trustcache_tag","ios_version","abi")
    header=["# Configuration check only. Reference XNU pins pending ABI qualification.","[os]",f'name = "{name}"']
    header.extend(f"{k} = {json.dumps(src['os'][k])}" for k in fields)
    (profile/"profile.toml").write_text("\n".join(header)+"\n"+(root/"iphone-inputs.toml").read_text()+
        'tool = "kits/XnuPrelink/emit_prelink.py"\nroots = '+json.dumps(roots)+"\n")
    with tempfile.TemporaryDirectory() as d:
        tmp=Path(d)
        shutil.copytree(repo/"scripts/unixnu",tmp/"scripts/unixnu",ignore=shutil.ignore_patterns("__pycache__"))
        for item in ("unixnu","feeds.toml","components.toml","devices.toml"):
            shutil.copyfile(repo/item,tmp/item)
        (tmp/"profiles").mkdir()
        (tmp/"profiles/arch").symlink_to(repo/"profiles/arch")
        (tmp/"profiles/os").symlink_to(stage/"profiles/os")
        args=[sys.executable,"-B","unixnu","defconfig","chenfeng_ios27_defconfig","-D",str(board),"--local",str(stage),"--out",str(tmp/"out")]
        r=subprocess.run(args,cwd=tmp,text=True,capture_output=True)
        print(r.stdout,r.stderr,flush=True)
        r.check_returncode()
        config,=(tmp/"out").rglob(".config")
        shutil.copyfile(config,stage/"resolved.config")
    report=dict(profile=name,roots=len(roots),dependencies=sorted(closure),hid_personalities=len(entry["IOKitPersonalities"]),defconfig="passed",soc="identity only")
    (stage/"result.json").write_text(json.dumps(report,indent=2)+"\n")

if __name__=="__main__":
    main()
