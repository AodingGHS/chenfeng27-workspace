#!/usr/bin/env python3
import json, pathlib
p = pathlib.Path('/home/sx/UniXNU/out/chenfeng/tree/build/native-ufs/compile-command.json')
rec = json.loads(p.read_text())
args = rec if isinstance(rec, list) else rec['arguments']
i = 0
for idx, a in enumerate(args):
    if a in ('-D', '-include', '-I', '-o', '-MF', '-MJ'):
        print(idx, repr(a), '->', repr(args[idx+1] if idx + 1 < len(args) else None))
        if idx > 60:
            break
