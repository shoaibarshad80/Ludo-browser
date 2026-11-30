#!/usr/bin/env python3
"""Generate the full icon set from public/icon-512.png:
- icon-192.png            (any-purpose 192)
- icon-maskable-192.png   (content scaled into 80% safe zone)
- icon-maskable-512.png
- apple-touch-icon.png    (180x180, opaque)
- favicon-32.png          (bonus modern icon)
Prints what it made. Idempotent."""
from PIL import Image
import os

PUB = "/home/z/my-project/public"
SRC = os.path.join(PUB, "icon-512.png")

im = Image.open(SRC).convert("RGBA")
print("source:", im.size, im.mode)

# background color: most common opaque edge color (badge ring), not the transparent corner
from collections import Counter
c = Counter()
for x in range(0, 512, 8):
    for y in list(range(0, 60, 4)) + list(range(452, 512, 4)):
        p = im.getpixel((x, y))
        if p[3] > 200:
            c[p[:3]] += 1
corner = c.most_common(1)[0][0] + (255,)
print("opaque edge bg:", corner)

def save(img, name):
    path = os.path.join(PUB, name)
    if img.mode == "RGBA":
        img.save(path, "PNG", optimize=True)
    else:
        img.save(path, "PNG", optimize=True)
    print(f"{name}: {img.size} {os.path.getsize(path)}B")

# plain 192
save(im.resize((192, 192), Image.LANCZOS), "icon-192.png")

# maskable: content shrunk to 78% inside a solid bg tile so circle-crop never clips art
def maskable(size):
    scale = 0.78
    bg = Image.new("RGBA", (size, size), corner)
    inner = int(size * scale)
    art = im.resize((inner, inner), Image.LANCZOS)
    off = (size - inner) // 2
    bg.paste(art, (off, off), art)
    return bg

save(maskable(192), "icon-maskable-192.png")
save(maskable(512), "icon-maskable-512.png")

# apple touch 180 opaque
apple = Image.new("RGB", (180, 180), corner[:3])
art = im.resize((180, 180), Image.LANCZOS)
apple.paste(art, (0, 0), art)
apple.save(os.path.join(PUB, "apple-touch-icon.png"), "PNG", optimize=True)
print("apple-touch-icon.png:", apple.size, os.path.getsize(os.path.join(PUB, 'apple-touch-icon.png')), "B")

# modern 32px favicon png
save(im.resize((32, 32), Image.LANCZOS), "favicon-32.png")
print("DONE")
