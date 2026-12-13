#!/usr/bin/env python3
"""Compare the property names of two ADT sidecars."""
import pathlib
import re
import sys

def names(path):
    data = pathlib.Path(path).read_bytes()
    out = []
    for match in re.finditer(rb"[ -~]{3,}", data):
        text = match.group().decode("ascii")
        if re.fullmatch(r"[a-z0-9][a-z0-9\-\.\,\#]*", text):
            out.append(text)
    return out

a = names(sys.argv[1])
b = names(sys.argv[2])
sa, sb = set(a), set(b)
print(f"--- only in {sys.argv[1]}")
for name in sorted(sa - sb):
    print("  ", name)
print(f"--- only in {sys.argv[2]}")
for name in sorted(sb - sa):
    print("  ", name)
