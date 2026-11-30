#!/usr/bin/env python3
"""Retint palace-bg.jpg from purple velvet to emerald velvet (hue shift -110deg)."""
from PIL import Image

SRC = '/home/z/my-project/src/app/palace-bg.jpg'
im = Image.open(SRC).convert('RGB')
hsv = im.convert('HSV')

# hue: purple ~190/255 (~268deg) -> emerald ~112/255 (~158deg): shift -78 buckets
shift = -78
h, s, v = hsv.split()
h = h.point(lambda x: (x + shift) % 256)
# soften saturation a touch so it reads as dark jade velvet, not neon green
s = s.point(lambda x: int(x * 0.82))

out = Image.merge('HSV', (h, s, v)).convert('RGB')
out.save(SRC, quality=88)
print('retinted:', out.size)
