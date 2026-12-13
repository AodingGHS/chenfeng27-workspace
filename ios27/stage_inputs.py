"""Stage only the four UniXNU firmware inputs. Never interact with a device."""
import hashlib, json, plistlib, zipfile
from read_manifest import Ranges, root, target

keys = ("KernelCache", "DeviceTree", "StaticTrustCache", "Cryptex1,SystemTrustCache")

def select(raw):
    m = plistlib.loads(raw)
    if (target["product"] not in m["SupportedProductTypes"] or
        m["ProductVersion"] != target["version"] or m["ProductBuildVersion"] != target["build"]):
        raise ValueError("Unexpected firmware")
    row, = (r for r in m["BuildIdentities"]
            if r["Info"]["DeviceClass"] == target["device_class"]
            and r["Info"]["Variant"] == target["variant"]
            and int(r["ApChipID"], 0) == target["chip_id"]
            and int(r["ApBoardID"], 0) == target["board_id"])
    paths = {k: row["Manifest"][k]["Info"]["Path"] for k in keys}
    expected = json.loads((root/"selected.json").read_text())["paths"]
    if any(expected[k] != paths[k] for k in keys):
        raise ValueError("Component selection changed")
    return paths, {k: row["Manifest"][k]["Digest"] for k in keys}

def stage(z):
    raw = (root/"BuildManifest.plist").read_bytes()
    if z.getinfo("BuildManifest.plist").file_size != len(raw) or z.read("BuildManifest.plist") != raw:
        raise ValueError("Archive manifest differs from local manifest")
    paths, digests = select(raw)
    out = root/"inputs"/target["build"]/target["device_class"]
    out.mkdir(parents=True, exist_ok=True)
    records = {}
    for k, name in paths.items():
        info = z.getinfo(name)
        if not 0 < info.file_size <= 256*1024**2:
            raise ValueError(name)
        print(k, info.file_size, flush=True)
        dest = out/k
        tmp = dest.with_suffix(".partial")
        h = hashlib.sha256()
        try:
            with z.open(info) as src, tmp.open("wb") as f:
                while data := src.read(4*1024**2):
                    f.write(data)
                    h.update(data)
            if tmp.stat().st_size != info.file_size:
                raise ValueError("Short input")
            if hashlib.sha384(tmp.read_bytes()).digest() != digests[k]:
                raise ValueError(f"Manifest digest mismatch: {k}")
            tmp.replace(dest)
        finally:
            tmp.unlink(missing_ok=True)
        records[k] = dict(path=name, size=info.file_size, sha256=h.hexdigest())
    (out/"inputs.json").write_text(json.dumps(records, indent=2)+"\n")
    print(out)

if __name__ == "__main__":
    with zipfile.ZipFile(Ranges()) as archive:
        stage(archive)
