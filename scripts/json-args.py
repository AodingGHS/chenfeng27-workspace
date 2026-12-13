#!/usr/bin/env python3
import json, pathlib, sys
p = pathlib.Path('/home/sx/UniXNU/out/chenfeng/tree/build/native-ufs/compile-command.json')
rec = json.loads(p.read_text())
args = rec if isinstance(rec, list) else rec['arguments']
hits = [a for a in args if 'pexpert' in a or 'meta' in a]
print('meta-related args:', hits[:6])
print('total args:', len(args))
print('has -include:', '-include' in args)
