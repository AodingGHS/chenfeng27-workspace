#!/usr/bin/env python3
"""Show the patched Summary snippet and validate the workflow YAML."""
import pathlib

path = pathlib.Path.home() / 'UniXNU-fork/.github/workflows/macos.yml'
text = path.read_text()
lines = text.splitlines()
start = next(i for i, line in enumerate(lines) if 'This workflow only checks' in line)
print('\n'.join(lines[start - 1:start + 8]))
print('=== yaml ===')
try:
    import yaml
except ModuleNotFoundError:
    print('pyyaml missing')
else:
    data = yaml.safe_load(text)
    print('yaml ok, jobs:', list(data.get('jobs', {})))
    steps = data['jobs']['build']['steps']
    print('steps:', len(steps))
    for step in steps:
        if step.get('name') == 'Summary':
            print('--- summary run block ---')
            print(step.get('run'))
