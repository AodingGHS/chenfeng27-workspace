#!/usr/bin/env python3
"""Crop and enlarge the register dump of the panic photo so the values are readable."""
import sys
from PIL import Image

src = sys.argv[1]
out_prefix = sys.argv[2]

img = Image.open(src)
w, h = img.size
print('source size:', w, h)

# The register dump occupies the middle band; split into a few crops and upscale each.
crops = {
    'top':    (0.05, 0.10, 0.95, 0.32),
    'mid':    (0.05, 0.30, 0.95, 0.55),
    'low':    (0.05, 0.50, 0.95, 0.80),
    'right':  (0.55, 0.25, 1.00, 0.75),
}
for name, (x0, y0, x1, y1) in crops.items():
    box = (int(x0 * w), int(y0 * h), int(x1 * w), int(y1 * h))
    crop = img.crop(box)
    scale = 2
    crop = crop.resize((crop.width * scale, crop.height * scale), Image.LANCZOS)
    path = f'{out_prefix}-{name}.png'
    crop.save(path)
    print('wrote', path, crop.size)
