"""Draws the grass picture: four kinds of dry coastal grass side by side, thin blades with
ragged tips, straw, olive and dead brown, dark at the foot. Writes every mip level itself,
thickening the thinned ones so that far grass keeps its body and does not shimmer.
  blender -b --factory-startup -P blades.py -- <out folder>"""
import sys, os
import numpy as np

OUT = sys.argv[sys.argv.index("--") + 1]
W, H = 256, 512
rng = np.random.default_rng(5)
STRAW = np.array([[168, 146, 100], [182, 164, 120], [150, 126, 82]])
OLIVE = np.array([[112, 112, 66], [132, 128, 76], [96, 100, 60]])
DEAD = np.array([[120, 94, 66], [138, 114, 86], [98, 80, 60]])

# blades, height share, spread of lean, how much they bend over, mix of straw/olive/dead, seed heads
KINDS = [
    (120, 0.95, 0.30, 0.35, (0.65, 0.15, 0.2), 0),     # upright straw
    (130, 0.72, 0.75, 1.00, (0.35, 0.40, 0.25), 0),    # spreading, lying, greener
    (90, 0.55, 0.55, 0.55, (0.30, 0.10, 0.60), 0),    # short dead stubble
    (70, 1.00, 0.28, 0.22, (0.80, 0.05, 0.15), 14),   # tall with seed heads
]

def cell(kind):
    count, tall, spread, bend, share, heads = KINDS[kind]
    col = np.zeros((H, W, 3)); a = np.zeros((H, W))
    yy, xx = np.mgrid[0:H, 0:W]
    def dab(px, py, r, c):
        x0, x1 = int(max(px - r - 2, 0)), int(min(px + r + 3, W)); y0, y1 = int(max(py - r - 2, 0)), int(min(py + r + 3, H))
        if x0 >= x1 or y0 >= y1:
            return
        cover = np.clip(r + 0.5 - np.hypot(xx[y0:y1, x0:x1] - px, yy[y0:y1, x0:x1] - py), 0, 1)
        col[y0:y1, x0:x1] += (c - col[y0:y1, x0:x1]) * cover[..., None]
        a[y0:y1, x0:x1] = np.maximum(a[y0:y1, x0:x1], cover)
    for b in range(count + heads):
        head = b >= count
        base = np.array([W * 0.5 + rng.normal(0, W * 0.085), H - 1.0])
        lean = rng.normal(0, spread * 0.55)
        length = H * tall * rng.uniform(0.35, 1.0) * (1.05 if head else 1.0)
        curve = np.sign(lean + 1e-3) * rng.uniform(0.1, 1.0) * bend * 1.6
        pal = [STRAW, OLIVE, DEAD][rng.choice(3, p=share)]
        tone = pal[rng.integers(3)] * rng.uniform(0.85, 1.12)
        wide = rng.uniform(2.6, 4.6) * (0.6 if head else 1.0)
        p = base.copy(); steps = int(length / 2.0); kink = rng.uniform(0.45, 0.9) if rng.random() < 0.12 else 2.0
        for s in range(steps):
            t = s / steps
            ang = lean + curve * t * t + (1.3 * np.sign(lean + 1e-3) if t > kink else 0.0)
            p = p + np.array([np.sin(ang), -np.cos(ang)]) * 2.0
            if p[0] < 4 or p[0] > W - 5 or p[1] < 4 or p[1] > H - 1:
                break
            # Dark and dull at the foot, bleached and broken at the tip.
            shade = 0.68 + 0.38 * min(t * 1.7, 1.0)
            dab(p[0], p[1], max(wide * (1.0 - t ** 1.6), 0.55), np.clip(tone * shade, 0, 255))
        if head:
            for k in range(12):
                dab(p[0] + rng.normal(0, 3), p[1] + k * 3.2, rng.uniform(1.5, 3.2), np.clip(tone * 0.9, 0, 255))
    # Colour bleeds into the see-through part, so edges do not fringe dark.
    mean = (col * (a > 0.5)[..., None]).sum((0, 1)) / max((a > 0.5).sum(), 1)
    col = col + mean * (1 - a)[..., None]
    return np.dstack([col / 255.0, a])

atlas = np.concatenate([cell(k) for k in range(4)], axis=1)
want = (atlas[..., 3] > 0.35).mean() * 0.8
levels = [atlas]
cur = atlas
while cur.shape[0] > 1 or cur.shape[1] > 1:
    h, w = cur.shape[0], cur.shape[1]
    if h > 1: cur = (cur[0::2] + cur[1::2]) / 2
    if w > 1: cur = (cur[:, 0::2] + cur[:, 1::2]) / 2
    out = cur.copy()
    lo, hi = 0.5, 6.0
    for _ in range(14):
        mid = (lo + hi) / 2
        if (out[..., 3] * mid > 0.35).mean() > want: hi = mid
        else: lo = mid
    out[..., 3] = np.clip(out[..., 3] * lo, 0, 1)
    levels.append(out)
with open(os.path.join(OUT, "blades.rgba"), "wb") as f:
    for level in levels:
        f.write((np.clip(level, 0, 1) * 255 + 0.5).astype(np.uint8).tobytes())
print("blades drawn, cover", want)
