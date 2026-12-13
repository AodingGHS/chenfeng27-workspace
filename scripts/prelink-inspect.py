#!/usr/bin/env python3
import json
import pathlib

p = pathlib.Path.home() / "UniXNU/out/chenfeng/kernel/kernel.json"
d = json.loads(p.read_text())
print("keys:", sorted(d.keys()))
for key in ("components", "images_modified", "codeless_components", "loadable"):
    v = d.get(key)
    kind = type(v).__name__
    size = len(v) if hasattr(v, "__len__") else "-"
    print(f"\n{key}: {kind} {size}")
    if isinstance(v, dict):
        for k in list(v)[:10]:
            print("   ", k, "->", str(v[k])[:140])
    elif isinstance(v, list):
        for e in v[:6]:
            print("   ", str(e)[:180])

print("\nbindings sample:", json.dumps(d.get("bindings", [])[:3], indent=1)[:600])
print("\nextents sample:", str(d.get("extents"))[:300])
