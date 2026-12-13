#!/usr/bin/env python3
"""Rotate the panic photo so the text reads horizontally, then save readable bands."""
import sys
from PIL import Image

src = sys.argv[1]
out_prefix = sys.argv[2]
img = Image.open(src)
print('source:', img.size)

# The phone was held sideways: rotate so the panic text is horizontal.
rot = img.rotate(-90, expand=True)   # clockwise
print('rotated:', rot.size)

w, h = rot.size
bands = {
    'r1': (0.00, 0.00, 1.00, 0.34),
    'r2': (0.00, 0.30, 1.00, 0.62),
    'r3': (0.00, 0.58, 1.00, 0.92),
}
for name, (x0, y0, x1, y1) in bands.items():
    box = (int(x0 * w), int(y0 * h), int(x1 * w), int(y1 * h))
    crop = rot.crop(box)
    crop = crop.resize((int(crop.width * 1.6), int(crop.height * 1.6)), Image.LANCZOS)
    path = f'{out_prefix}-{name}.png'
    crop.save(path)
    print('wrote', path, crop.size)
