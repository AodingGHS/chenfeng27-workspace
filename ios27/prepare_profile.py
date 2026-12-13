"""Verify local inputs and generate a partial config, never change the active board."""
import hashlib, json, os, struct, sys, tempfile, tomllib
from pathlib import Path
from types import SimpleNamespace
from stage_inputs import keys, root, select, target

def verify(folder):
    _, digests = select((root/"BuildManifest.plist").read_bytes())
    for k in keys:
        if hashlib.sha384((folder/k).read_bytes()).digest() != digests[k]:
            raise ValueError("Manifest digest mismatch: " + k)

def main():
    folder = root/"inputs"/target["build"]/target["device_class"]
    verify(folder)
    sys.path.insert(0, str(Path.home()/"UniXNU"/"scripts"))
    from unixnu.ipsw import kernelcache
    with tempfile.TemporaryDirectory(dir=folder) as d:
        src = SimpleNamespace(cache=Path(d), read=lambda k: (folder/k).read_bytes())
        decoded = kernelcache(SimpleNamespace(board={}), src)
        data = decoded.read_bytes()
        magic, cpu, subtype, kind = struct.unpack_from("<4I", data)
        print("Mach-O:", len(data), hex(cpu), hex(subtype), hex(kind))
        if magic != 0xfeedfacf or cpu != 0x100000c or subtype & 0xffffff != 2 or kind != 12:
            raise ValueError("Expected arm64e MH_FILESET")
        pin = hashlib.sha256(data).hexdigest()
        os.replace(decoded, folder/"kernelcache.decompressed")
    lines = ["# Partial firmware configuration only. Not a bootable board.", "[ipsw]"]
    for name in ("url","product","version","build","device_class","chip_id","board_id"):
        lines.append(f"{name} = {json.dumps(target[name])}")
    lines.extend(["fetch = "+json.dumps(keys), "", "[kernel.prelink]",
                  f'kernelcache_sha256 = "{pin}"', ""])
    text = "\n".join(lines)
    tomllib.loads(text)
    (root/"iphone-inputs.toml").write_text(text)
    print(pin)

if __name__ == "__main__":
    main()
