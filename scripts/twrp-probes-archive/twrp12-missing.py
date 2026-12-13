#!/usr/bin/env python3
"""List manifest projects whose working-tree directory is missing or empty."""
import os
import re
import xml.etree.ElementTree as ET

ROOT = os.path.expanduser("~/twrp12")
MF = os.path.join(ROOT, ".repo/manifests")

projects = {}
for name in ("default.xml", "twrp-default.xml"):
    p = os.path.join(MF, name)
    if not os.path.exists(p):
        continue
    root = ET.parse(p).getroot()
    for el in root:
        if el.tag == "project":
            path = el.get("path") or el.get("name")
            projects[path] = {
                "name": el.get("name"),
                "path": path,
                "remote": el.get("remote", "aosp"),
                "rev": el.get("revision", ""),
            }
        elif el.tag == "remove-project":
            projects.pop(el.get("path", el.get("name")), None)

missing = []
for path, info in sorted(projects.items()):
    full = os.path.join(ROOT, path)
    ok = os.path.isdir(full) and any(os.scandir(full))
    if not ok:
        missing.append(info)

print("total projects:", len(projects))
print("missing:", len(missing))
for m in missing:
    print("%-45s %-12s %-25s %s" % (m["path"], m["remote"], m["name"], m["rev"]))
