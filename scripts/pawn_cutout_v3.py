#!/usr/bin/env python3
"""Pawn cutout v3: no dim-clamp (glossy bodies have dark saturated shading),
plain objectness = max(sat*1.5, (v-0.34)/0.26), keep largest component."""
from PIL import Image
import colorsys
from collections import deque

RAW = '/home/z/my-project/assets_raw'
P3D = '/home/z/my-project/public/3d'


def cutout(path):
    im = Image.open(path).convert('RGBA')
    w, h = im.size
    px = im.load()
    mask = [[False] * w for _ in range(h)]
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a == 0:
                continue
            h_, s_, v_ = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
            a1 = s_ * 1.5
            a2 = (v_ - 0.34) / 0.26
            if max(a1, a2) >= 0.5:
                mask[y][x] = True
    comp = [[0] * w for _ in range(h)]
    sizes = {}
    cid = 0
    for y0 in range(h):
        for x0 in range(w):
            if mask[y0][x0] and comp[y0][x0] == 0:
                cid += 1
                q = deque([(x0, y0)])
                comp[y0][x0] = cid
                n = 0
                while q:
                    x, y = q.popleft()
                    n += 1
                    for dy in (-1, 0, 1):
                        for dx in (-1, 0, 1):
                            xx, yy = x + dx, y + dy
                            if 0 <= xx < w and 0 <= yy < h and mask[yy][xx] and comp[yy][xx] == 0:
                                comp[yy][xx] = cid
                                q.append((xx, yy))
                sizes[cid] = n
    main = max(sizes, key=sizes.get)
    obj = [[comp[y][x] == main for x in range(w)] for y in range(h)]
    # hole fill via outside-flood
    outside = [[False] * w for _ in range(h)]
    q = deque()
    for x in range(w):
        for y in (0, h - 1):
            if not obj[y][x]:
                outside[y][x] = True; q.append((x, y))
    for y in range(h):
        for x in (0, w - 1):
            if not obj[y][x] and not outside[y][x]:
                outside[y][x] = True; q.append((x, y))
    while q:
        x, y = q.popleft()
        for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            xx, yy = x + dx, y + dy
            if 0 <= xx < w and 0 <= yy < h and not obj[yy][xx] and not outside[yy][xx]:
                outside[yy][xx] = True
                q.append((xx, yy))
    out = Image.new('RGBA', (w, h))
    opx = out.load()
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if obj[y][x] or not outside[y][x]:
                opx[x, y] = (r, g, b, a)
            else:
                opx[x, y] = (r, g, b, 0)
    # feather
    for y in range(h):
        for x in range(w):
            if obj[y][x]:
                n = 0
                for dy in (-1, 0, 1):
                    for dx in (-1, 0, 1):
                        xx, yy = x + dx, y + dy
                        if not (0 <= xx < w and 0 <= yy < h) or not (obj[yy][xx] or not outside[yy][xx]):
                            n += 1
                if n >= 3:
                    r, g, b, a = opx[x, y]
                    opx[x, y] = (r, g, b, int(a * 0.55))
    bbox = out.getbbox()
    if bbox:
        l, t, r_, b_ = bbox
        out = out.crop((max(0, l - 8), max(0, t - 8), min(w, r_ + 8), min(h, b_ + 8)))
    return out


for name in ('pawn2', 'pawn4'):
    out = cutout(f'{RAW}/{name}.png')
    if max(out.size) > 640:
        r = 640 / max(out.size)
        out = out.resize((int(out.width * r), int(out.height * r)), Image.LANCZOS)
    out.save(f'{P3D}/{name}.webp', 'WEBP', quality=90)
    print(name, '->', out.size)

# preview on tile colors
canvas = Image.new('RGBA', (680, 360), (0, 0, 0, 0))
from PIL import ImageDraw
d = ImageDraw.Draw(canvas)
d.rectangle((0, 0, 340, 360), fill=(211, 146, 15, 255))   # gold tile
d.rectangle((340, 0, 680, 360), fill=(28, 92, 168, 255))  # blue tile
for i, n in enumerate(('pawn2', 'pawn4')):
    im = Image.open(f'{P3D}/{n}.webp').convert('RGBA')
    im.thumbnail((320, 340))
    canvas.paste(im, (10 + i * 340, 10), im)
canvas.save('/tmp/asset_check3.png')
print('ok')
