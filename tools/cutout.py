"""Cut Midjourney sticker figures off their coloured paper background.

usage: python cutout.py <raw_dir> <out_dir> name:cx,cy,size [...]
cx, cy, size are the face square as fractions of the image width.
"""
import sys
from collections import deque
import numpy as np
from PIL import Image, ImageFilter, ImageDraw

MAX_H = 1200
FACE = 400


def background_mask(rgb):
    r, g, b = [rgb[..., i].astype(int) for i in range(3)]
    mx = np.maximum(np.maximum(r, g), b)
    mn = np.minimum(np.minimum(r, g), b)
    sat = (mx - mn) / np.maximum(mx, 1)
    # Raspberry / magenta paper and its shadow: red well above green, blue
    # above green, clearly saturated. The cream sticker border is none of these.
    return ((r - g > 45) & (b - g > 5) & (sat > 0.35)) | ((r - g > 15) & (mx < 150))


def flood_from_edges(mask):
    h, w = mask.shape
    seen = np.zeros_like(mask)
    q = deque()
    for x in range(w):
        for y in (0, h - 1):
            if mask[y, x] and not seen[y, x]:
                seen[y, x] = True
                q.append((y, x))
    for y in range(h):
        for x in (0, w - 1):
            if mask[y, x] and not seen[y, x]:
                seen[y, x] = True
                q.append((y, x))
    while q:
        y, x = q.popleft()
        for ny, nx in ((y + 1, x), (y - 1, x), (y, x + 1), (y, x - 1)):
            if 0 <= ny < h and 0 <= nx < w and mask[ny, nx] and not seen[ny, nx]:
                seen[ny, nx] = True
                q.append((ny, nx))
    return seen


def cut(path):
    im = Image.open(path).convert("RGB")
    rgb = np.asarray(im)
    bg = flood_from_edges(background_mask(rgb))
    alpha = Image.fromarray(np.where(bg, 0, 255).astype(np.uint8))
    # Pull the edge in a touch so no pink fringe survives, then soften it.
    alpha = alpha.filter(ImageFilter.MinFilter(7)).filter(ImageFilter.GaussianBlur(1.2))
    out = im.copy()
    out.putalpha(alpha)
    box = out.getbbox()
    return out, box


def face_badge(full, cx, cy, size):
    w = full.width
    s = int(size * w)
    x0, y0 = int(cx * w - s / 2), int(cy * w - s / 2)
    crop = full.crop((x0, y0, x0 + s, y0 + s)).resize((FACE, FACE), Image.LANCZOS)
    # A round badge: cream disc, the picture on it, a white rim.
    k = 4
    big = FACE * k
    disc = Image.new("L", (big, big), 0)
    ImageDraw.Draw(disc).ellipse((0, 0, big - 1, big - 1), fill=255)
    disc = disc.resize((FACE, FACE), Image.LANCZOS)
    inner = Image.new("L", (big, big), 0)
    pad = 14 * k
    ImageDraw.Draw(inner).ellipse((pad, pad, big - 1 - pad, big - 1 - pad), fill=255)
    inner = inner.resize((FACE, FACE), Image.LANCZOS)
    base = Image.new("RGBA", (FACE, FACE), (250, 246, 236, 255))
    base.alpha_composite(crop)
    badge = Image.new("RGBA", (FACE, FACE), (255, 255, 255, 0))
    white = Image.new("RGBA", (FACE, FACE), (255, 255, 255, 255))
    badge.paste(white, (0, 0), disc)
    badge.paste(base, (0, 0), inner)
    return badge


def main():
    raw, out_dir = sys.argv[1], sys.argv[2]
    for spec in sys.argv[3:]:
        name, nums = spec.split(":")
        cx, cy, size = (float(v) for v in nums.split(","))
        full, box = cut(f"{raw}/{name}_body.png")
        face_badge(full, cx, cy, size).save(f"{out_dir}/{name}.png")
        body = full.crop(box)
        if body.height > MAX_H:
            body = body.resize((round(body.width * MAX_H / body.height), MAX_H), Image.LANCZOS)
        body.save(f"{out_dir}/{name}_body.png")
        print(name, "body", body.size, "face", (FACE, FACE))


if __name__ == "__main__":
    main()

