#!/usr/bin/env python3
"""UI/HCI polish pass asset fixes:
1. robot.webp: purple body -> emerald teal (no-violet rule)
2. crown/gem/pawn2/pawn4 webp: remove leftover dark studio background
   (matte corners show as gray squares on the lobby tiles / shop cards)
"""
from PIL import Image
import os

P3D = '/home/z/my-project/public/3d'
RAW = '/home/z/my-project/assets_raw'


def shift_hue(img, deg, sat_mul=1.0):
    """Hue-shift saturated pixels only (keeps silver/gray parts)."""
    img = img.convert('RGBA')
    px = img.load()
    w, h = img.size
    import colorsys
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a == 0:
                continue
            h_, s_, v_ = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
            if s_ > 0.12:  # skip grays/silver
                h_ = (h_ + deg / 360.0) % 1.0
                s_ = min(1.0, s_ * sat_mul)
                r2, g2, b2 = colorsys.hsv_to_rgb(h_, s_, v_)
                px[x, y] = (int(r2 * 255), int(g2 * 255), int(b2 * 255), a)
    return img


def cutout(img, sat_thr=0.14, val_thr=0.42, feather=1.5):
    """Remove dark desaturated studio background -> alpha 0, soft edge."""
    img = img.convert('RGBA')
    px = img.load()
    w, h = img.size
    import colorsys
    # collect mask first
    mask = [[False] * w for _ in range(h)]
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a == 0:
                mask[y][x] = True
                continue
            h_, s_, v_ = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
            # dark + unsaturated = background matte
            if s_ < sat_thr and v_ < val_thr:
                mask[y][x] = True
    # feather: alpha proportional to "objectness" near edges
    out = Image.new('RGBA', (w, h))
    opx = out.load()
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if mask[y][x]:
                opx[x, y] = (r, g, b, 0)
            else:
                # count transparent neighbors in 3x3 for soft edge
                n = 0
                for dy in (-1, 0, 1):
                    for dx in (-1, 0, 1):
                        yy, xx = y + dy, x + dx
                        if 0 <= yy < h and 0 <= xx < w and mask[yy][xx]:
                            n += 1
                if n >= 5:  # mostly surrounded by bg -> soften
                    opx[x, y] = (r, g, b, int(a * 0.35))
                else:
                    opx[x, y] = (r, g, b, a)
    return out


def trim(img, pad=6):
    bbox = img.getbbox()
    if not bbox:
        return img
    l, t, r, b = bbox
    l = max(0, l - pad); t = max(0, t - pad)
    r = min(img.width, r + pad); b = min(img.height, b + pad)
    return img.crop((l, t, r, b))


# 1) robot: purple (~275deg) -> emerald teal (~160deg): shift -115
src = Image.open(f'{P3D}/robot.webp')
robot = shift_hue(src, -115, sat_mul=0.92)
trim(robot).save(f'{P3D}/robot.webp', 'WEBP', quality=92)
print('robot retinted ->', robot.size)

# 2) cutouts from raw pngs (higher quality source)
for name, s_thr, v_thr in (
    ('crown', 0.16, 0.38),
    ('gem', 0.14, 0.34),
    ('pawn2', 0.12, 0.36),
    ('pawn4', 0.12, 0.36),
):
    src_path = f'{RAW}/{name}.png' if os.path.exists(f'{RAW}/{name}.png') else f'{P3D}/{name}.webp'
    im = Image.open(src_path)
    out = cutout(im, s_thr, v_thr)
    out = trim(out)
    out.save(f'{P3D}/{name}.webp', 'WEBP', quality=92)
    print(name, 'cutout ->', out.size)
print('DONE')
