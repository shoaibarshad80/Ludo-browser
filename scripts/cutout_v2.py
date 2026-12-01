#!/usr/bin/env python3
"""Cutout v2: objectness alpha + keep-largest-component + hole fill + feather.
Works on the studio raws (dark neutral bg, bright saturated objects)."""
from PIL import Image
import colorsys
from collections import deque

RAW = '/home/z/my-project/assets_raw'
P3D = '/home/z/my-project/public/3d'


def objectness(r, g, b):
    h_, s_, v_ = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
    a1 = s_ * 1.5
    a2 = (v_ - 0.40) / 0.28
    # dark saturated floor reflections: saturated but dim -> weak
    if v_ < 0.45:
        a1 = min(a1, 0.35)
    return max(a1, a2)


def cutout_v2(path, min_main_frac=0.02):
    im = Image.open(path).convert('RGBA')
    w, h = im.size
    px = im.load()
    # binary mask
    mask = [[False] * w for _ in range(h)]
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a == 0:
                continue
            if objectness(r, g, b) >= 0.5:
                mask[y][x] = True
    # connected components (8-conn), keep largest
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
    if not sizes:
        print('!! no object', path)
        return None
    main = max(sizes, key=sizes.get)
    obj = [[comp[y][x] == main for x in range(w)] for y in range(h)]
    # hole fill: bg-connected = flood of NOT obj from border
    outside = [[False] * w for _ in range(h)]
    q = deque()
    for x in range(w):
        for y in (0, h - 1):
            if not obj[y][x] and not outside[y][x]:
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
                # object or interior hole -> keep pixel (holes stay opaque)
                opx[x, y] = (r, g, b, a)
            else:
                opx[x, y] = (r, g, b, 0)
    # feather: soften 1px boundary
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
    return out


def trim(img, pad=8):
    bbox = img.getbbox()
    if not bbox:
        return img
    l, t, r, b = bbox
    return img.crop((max(0, l - pad), max(0, t - pad), min(img.width, r + pad), min(img.height, b + pad)))


for name in ('crown', 'gem', 'pawn2', 'pawn4'):
    out = cutout_v2(f'{RAW}/{name}.png')
    if out is not None:
        out = trim(out)
        # cap size to keep webp light
        if max(out.size) > 640:
            r = 640 / max(out.size)
            out = out.resize((int(out.width * r), int(out.height * r)), Image.LANCZOS)
        out.save(f'{P3D}/{name}.webp', 'WEBP', quality=90)
        print(name, '->', out.size)
print('DONE')
