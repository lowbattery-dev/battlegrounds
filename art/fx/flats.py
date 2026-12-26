# Paints the muzzle flashes, the bullet marks (colour, normal and shine) and the soft red
# blobs for a hurt screen. Run: blender -b --factory-startup -t 3 -P art/fx/flats.py -- all
import os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import *


def coords(n):
    ax = ((np.arange(n) + 0.5) / n * 2 - 1).astype(np.float32)
    x, y = np.meshgrid(ax, -ax)
    return x, y


# ------------------------------------------------------------------ muzzle flashes

def flame(heat):
    """Additive colour from how hot the gas is: deep orange thinning to pale yellow."""
    stops = [0.0, 0.18, 0.4, 0.7, 1.0, 1.5]
    r = np.interp(heat, stops, [0, 0.42, 0.95, 1.0, 1.0, 1.0])
    g = np.interp(heat, stops, [0, 0.10, 0.40, 0.68, 0.87, 0.98])
    b = np.interp(heat, stops, [0, 0.015, 0.07, 0.22, 0.52, 0.85])
    return np.dstack([r, g, b])


def front_flash(i, n=256):
    rng = np.random.default_rng(200 + i)
    x, y = coords(n)
    wx = x + (fbm(x * 3.5 + i * 3.1, y * 3.5, 1.0, 4) - 0.5) * 0.45
    wy = y + (fbm(x * 3.5, y * 3.5 + i * 5.7, 2.0, 4) - 0.5) * 0.45
    heat = 1.1 * np.exp(-((wx ** 2 + wy ** 2) / 0.05))
    for k in range(rng.integers(3, 8)):
        th = rng.random() * 6.283
        along = wx * np.cos(th) + wy * np.sin(th)
        side = -wx * np.sin(th) + wy * np.cos(th)
        long = rng.uniform(0.3, 0.92); wide = rng.uniform(0.08, 0.22)
        u = np.clip(along / long, 0, 1)
        lobe = np.exp(-(side / (wide * (0.5 + 1.2 * u * (1.05 - u)))) ** 2) * np.clip(1 - u ** 1.6, 0, 1)
        heat += np.where(along > 0, lobe, 0) * rng.uniform(0.45, 0.95)
    gas = fbm(wx * 7 + i, wy * 7, 3.0, 4, 0.62)
    heat *= np.clip(0.15 + (gas - 0.27) * 2.4, 0, 1.6)
    heat *= smooth(1.0, 0.8, np.hypot(x, y))
    return heat


def side_flash(i, n=256):
    """Seen from the side, leaving the muzzle at the left edge."""
    rng = np.random.default_rng(300 + i)
    x, y = coords(n)
    u = (x + 0.94) / 1.88
    wx = u + (fbm(x * 4 + i * 2.7, y * 4, 1.0, 4) - 0.5) * 0.22 * smooth(0, 0.35, u)
    wy = y + (fbm(x * 4, y * 4 + i * 4.3, 2.0, 4) - 0.5) * 0.5 * smooth(0, 0.3, u)
    long = rng.uniform(0.6, 0.98)
    v = np.clip(wx / long, 0, 1)
    wide = 0.035 + rng.uniform(0.22, 0.4) * np.sin(np.clip(v * rng.uniform(0.8, 1.1), 0, 1) * 3.14159) ** 0.8
    heat = np.exp(-(wy / wide) ** 2) * np.clip(1 - v ** 2.2, 0, 1) * (wx > -0.02)
    # Side jets out of the brake or flash hider.
    for k in range(rng.integers(0, 4)):
        th = rng.uniform(0.5, 1.5) * (1 if rng.random() < 0.5 else -1)
        ax = (wx - rng.uniform(0.02, 0.18)) * 1.88
        along = ax * np.cos(th) + wy * np.sin(th); side = -ax * np.sin(th) + wy * np.cos(th)
        a = np.clip(along / rng.uniform(0.3, 0.65), 0, 1)
        heat += np.where(along > 0, np.exp(-(side / (0.04 + 0.12 * a)) ** 2) * (1 - a), 0) * 0.8
    # Two or three brighter knots along the jet.
    for k in range(rng.integers(1, 4)):
        c = rng.uniform(0.08, 0.5) * long
        heat += 0.55 * np.exp(-((wx - c) / 0.07) ** 2 - (wy / 0.13) ** 2)
    gas = fbm(wx * 9 - i, wy * 8, 5.0, 4, 0.62)
    heat *= np.clip(0.25 + (gas - 0.28) * 2.3, 0, 1.6)
    heat += 0.9 * np.exp(-((u - 0.03) / 0.06) ** 2 - (y / 0.1) ** 2)
    heat *= smooth(1.0, 0.86, np.abs(y)) * smooth(0.0, 0.03, u + 0.01) * smooth(1.0, 0.9, x)
    return heat


def muzzle():
    n = 128
    sheet = np.zeros((4 * n, 8 * n, 3), np.float32)
    for i in range(32):
        img = flame(front_flash(i) if i < 16 else side_flash(i - 16))
        row, col = divmod(i, 8)
        sheet[row * n:(row + 1) * n, col * n:(col + 1) * n] = shrink(img, 2)
    png("muzzle.png", sheet)


# ------------------------------------------------------------------ bullet marks

def paint(colour, rgb, amount):
    """Lay rgb over the straight-alpha picture colour."""
    a = np.clip(amount, 0, 1)
    out_a = a + colour[..., 3] * (1 - a)
    rgb = np.broadcast_to(np.asarray(rgb, np.float32), colour[..., :3].shape)
    colour[..., :3] = (rgb * a[..., None] + colour[..., :3] * (colour[..., 3] * (1 - a))[..., None]) / np.maximum(out_a, 1e-4)[..., None]
    colour[..., 3] = out_a


def blank(n, rgb):
    c = np.zeros((n, n, 4), np.float32)
    c[..., :3] = rgb
    return c


def ragged(x, y, seed, scale, amount):
    """Distance from the middle, pushed about by noise."""
    return np.hypot(x, y) + (fbm(x * scale + seed, y * scale, seed * 0.37, 5, 0.6) - 0.5) * amount


def cracks(x, y, rng, count, start, end, width):
    r = np.hypot(x, y); th = np.arctan2(y, x)
    out = np.zeros_like(x)
    for k in range(count):
        a = rng.random() * 6.283; far = rng.uniform(start + 0.15, end)
        wander = (fbm(r * 7 + k * 13, k * 3.7, 0.5, 3) - 0.5) * 1.1
        off = np.abs(np.angle(np.exp(1j * (th - a - wander)))) * r
        thick = width * np.clip(1 - (r - start) / (far - start), 0, 1)
        out = np.maximum(out, smooth(1.0, 0.3, off / np.maximum(thick, 1e-4)) * (r > start * 0.6) * (r < far))
    return out


def facets(x, y, rng, count, spread):
    """Broken stone: each cell is a small flat slope."""
    pts = rng.uniform(-spread, spread, (count, 2)); slope = rng.uniform(-1, 1, (count, 2)); lift = rng.uniform(-1, 1, count)
    wx = x + (fbm(x * 9, y * 9, 3.0, 3) - 0.5) * 0.12; wy = y + (fbm(x * 9, y * 9, 8.0, 3) - 0.5) * 0.12
    d = (wx[..., None] - pts[:, 0]) ** 2 + (wy[..., None] - pts[:, 1]) ** 2
    i = np.argmin(d, axis=2)
    return (wx - pts[i, 0]) * slope[i, 0] + (wy - pts[i, 1]) * slope[i, 1] + lift[i] * 0.06, lift[i]


def concrete(i, x, y):
    rng = np.random.default_rng(400 + i)
    fine = fbm(x * 22 + i, y * 22, 1.0, 4, 0.65)
    r = ragged(x, y, i * 3.1, 3.0, 0.42)
    crater = smooth(0.56, 0.44, r)
    hole = smooth(0.19, 0.12, ragged(x, y, i + 20, 6.0, 0.14))
    f, shade = facets(x, y, rng, 26, 0.6)
    height = -crater * (0.10 + 0.30 * np.clip(1 - r / 0.5, 0, 1) ** 1.3 - f * 0.55) - hole * 0.22 + (fine - 0.5) * 0.05 * smooth(0.9, 0.4, r)
    c = blank(x.shape[0], (0.62, 0.61, 0.58))
    dust = smooth(1.0, 0.45, ragged(x, y, i + 7, 2.2, 0.8)) * (0.25 + 0.5 * fbm(x * 8, y * 8, i, 3))
    paint(c, (0.70, 0.68, 0.63), dust * 0.8)
    stone = 0.56 + shade * 0.07 + (fine - 0.5) * 0.45
    paint(c, np.dstack([stone, stone * 0.97, stone * 0.92]), crater)
    # Dark pebbles showing in the broken face.
    paint(c, (0.24, 0.23, 0.22), crater * smooth(0.66, 0.72, fbm(x * 9, y * 9 + i, 4.0, 2)))
    paint(c, (0.17, 0.16, 0.15), cracks(x, y, rng, 6, 0.3, 0.95, 0.028) * 0.85)
    paint(c, (0.22, 0.21, 0.20), smooth(0.34, 0.14, r) * 0.55)
    paint(c, (0.055, 0.05, 0.048), hole)
    for k in range(34):
        p = rng.normal(0, 0.36, 2); s = 0.008 + rng.random() ** 2 * 0.035
        m = smooth(s, s * 0.5, np.hypot(x - p[0], y - p[1]))
        paint(c, (0.7, 0.68, 0.63) if rng.random() < 0.6 else (0.25, 0.24, 0.23), m * 0.9)
        height += m * s * 0.8
    return c, height, np.zeros_like(x)


def painted_steel(i, x, y):
    rng = np.random.default_rng(500 + i)
    r = np.hypot(x, y)
    fine = fbm(x * 18 + i, y * 18, 2.0, 3, 0.6)
    flake = ragged(x, y, i * 5.3, 4.2, 0.55)
    bare = smooth(0.43, 0.40, flake)
    primer = smooth(0.52, 0.49, flake)
    dent = -0.26 * np.exp(-(r / 0.3) ** 2.4) + 0.075 * np.exp(-((r - 0.33) / 0.07) ** 2)
    height = dent + primer * -0.012 + bare * -0.012 + (fine - 0.5) * 0.012 * bare
    c = blank(x.shape[0], (0.2, 0.2, 0.2))
    paint(c, (0.11, 0.105, 0.1), smooth(0.9, 0.3, ragged(x, y, i, 3.0, 0.7)) * 0.45)
    paint(c, (0.36, 0.20, 0.13), primer)
    steel = 0.66 + (fine - 0.5) * 0.3
    # Metal smeared outward in thin rays.
    th = np.arctan2(y, x)
    rays = fbm(th * 9 + i * 7, r * 2.0, 0.5, 3)
    paint(c, np.dstack([steel, steel * 1.01, steel * 1.03]), bare)
    paint(c, (0.82, 0.83, 0.84), smooth(0.58, 0.72, rays) * smooth(0.72, 0.3, r) * smooth(0.14, 0.24, r) * 0.9)
    lead = smooth(0.2, 0.08, ragged(x, y, i + 3, 7.0, 0.2))
    paint(c, (0.24, 0.245, 0.26), lead * 0.95)
    paint(c, (0.09, 0.09, 0.095), smooth(0.07, 0.03, ragged(x, y, i + 9, 9.0, 0.1)) * 0.8)
    shine = np.clip(bare + lead * 0.2, 0, 1)
    return c, height, shine


def thin_steel(i, x, y):
    rng = np.random.default_rng(600 + i)
    r = np.hypot(x, y); th = np.arctan2(y, x)
    rim = ragged(x, y, i + 2, 5.0, 0.09)
    hole = smooth(0.20, 0.17, rim)
    petals = 0.6 + 0.4 * np.sin(th * rng.integers(5, 8) + i + fbm(th * 2 + i, r, 0.3, 2) * 5)
    lip = np.exp(-((r - 0.235) / 0.065) ** 2) * (1 - hole)
    height = lip * (0.12 + 0.12 * petals) - 0.05 * np.exp(-(r / 0.45) ** 2) - hole * 0.1
    c = blank(x.shape[0], (0.2, 0.2, 0.2))
    paint(c, (0.1, 0.095, 0.09), smooth(0.7, 0.25, ragged(x, y, i, 3.0, 0.6)) * 0.4)
    paint(c, (0.36, 0.20, 0.13), smooth(0.40, 0.37, ragged(x, y, i + 4, 6.0, 0.3)))
    paint(c, (0.68, 0.69, 0.71), smooth(0.33, 0.30, ragged(x, y, i + 5, 7.0, 0.18)))
    paint(c, (0.33, 0.33, 0.35), smooth(0.25, 0.20, rim) * 0.8)
    paint(c, (0.02, 0.02, 0.022), hole)
    paint(c, (0.14, 0.13, 0.12), cracks(x, y, rng, 4, 0.18, 0.42, 0.02))
    return c, height, smooth(0.34, 0.30, r) * (1 - hole)


def wood(i, x, y):
    rng = np.random.default_rng(700 + i)
    # Grain runs up and down.
    grain = fbm(x * 17 + i * 11, y * 1.6, 1.0, 4, 0.6)
    fibre = fbm(x * 40, y * 4 + i, 2.0, 3)
    pull = 1 + (grain - 0.5) * 3.2
    torn = np.hypot(x * 2.3, y / np.clip(pull, 0.35, 2.2) * 1.05) + (fbm(x * 8, y * 4, i, 3) - 0.5) * 0.25
    split = smooth(0.82, 0.70, torn)
    hole = smooth(0.22, 0.14, np.hypot(x * 1.25, y * 0.8) + (fibre - 0.5) * 0.22)
    height = -split * (0.07 + 0.12 * smooth(0.7, 0.2, torn)) + split * (grain - 0.5) * 0.5 - hole * 0.25
    c = blank(x.shape[0], (0.3, 0.2, 0.11))
    paint(c, (0.16, 0.11, 0.07), smooth(0.9, 0.35, np.hypot(x * 1.6, y) + (grain - 0.5) * 0.4) * 0.4)
    tone = np.clip(0.5 + (grain - 0.5) * 2.4 + (fibre - 0.5) * 1.0, 0, 1)[..., None]
    paint(c, np.float32((0.42, 0.27, 0.13)) * (1 - tone) + np.float32((0.84, 0.66, 0.40)) * tone, split)
    # Slivers lifting off along the grain.
    for k in range(rng.integers(4, 8)):
        x0 = rng.uniform(-0.25, 0.25); y0 = rng.uniform(0.15, 0.45) * (1 if rng.random() < 0.5 else -1)
        long = rng.uniform(0.2, 0.5); lean = x0 * 0.35 + rng.uniform(-0.12, 0.12)
        u = np.clip((y - y0) / (long * np.sign(y0)), 0, 1)
        d = np.abs(x - x0 - lean * u)
        m = smooth(1.0, 0.5, d / np.maximum(0.035 * (1 - u), 1e-3)) * ((y - y0) * np.sign(y0) > -0.04) * (u < 0.98)
        paint(c, (0.88, 0.72, 0.47), m)
        height += m * 0.1
        shadow = smooth(1.0, 0.4, np.abs(x - x0 - lean * u - 0.035) / 0.028) * ((y - y0) * np.sign(y0) > 0) * (u < 0.9) * (1 - m)
        paint(c, (0.14, 0.09, 0.05), shadow * 0.7)
    paint(c, (0.06, 0.038, 0.022), hole)
    return c, height, np.zeros_like(x)


def dirt(i, x, y):
    rng = np.random.default_rng(800 + i)
    r = ragged(x, y, i * 2.3, 3.0, 0.4)
    clump = fbm(x * 12 + i, y * 12, 3.0, 4, 0.65)
    pit = smooth(0.42, 0.2, r)
    ring = np.exp(-((r - 0.45) / 0.13) ** 2)
    height = -pit * 0.3 + ring * (0.06 + (clump - 0.4) * 0.4) + (clump - 0.5) * 0.1 * smooth(0.85, 0.4, r)
    c = blank(x.shape[0], (0.36, 0.28, 0.19))
    spread = smooth(0.95, 0.4, ragged(x, y, i + 5, 2.5, 0.9))
    tone = (0.85 + (clump - 0.5) * 1.6)[..., None]
    paint(c, np.float32((0.30, 0.22, 0.145)) * tone, spread * smooth(0.35, 0.6, clump + ring * 0.35))
    paint(c, np.float32((0.22, 0.16, 0.105)) * tone, smooth(0.5, 0.36, r))
    paint(c, (0.09, 0.065, 0.045), pit * 0.9)
    for k in range(60):
        th = rng.random() * 6.283; far = abs(rng.normal(0.45, 0.2)); s = 0.012 + rng.random() ** 3 * 0.06
        px, py = far * np.cos(th), far * np.sin(th)
        d = np.hypot(x - px, (y - py) * rng.uniform(0.7, 1.4))
        m = smooth(s, s * 0.6, d)
        paint(c, np.float32((0.42, 0.33, 0.23)) * rng.uniform(0.55, 1.15), m * smooth(1.0, 0.7, np.hypot(x, y)))
        height += np.sqrt(np.clip(1 - (d / s) ** 2, 0, 1)) * s * 1.2
    return c, height, np.zeros_like(x)


def scorch(i, x, y):
    rng = np.random.default_rng(900 + i)
    r = np.hypot(x, y); th = np.arctan2(y, x)
    fine = fbm(x * 18 + i, y * 18, 1.0, 5, 0.65)
    rays = fbm(np.cos(th) * 7 + i * 9, np.sin(th) * 7, r * 1.2, 4, 0.6)
    soot = smooth(0.98, 0.15, r - (rays - 0.5) * 0.9 + (fbm(x * 4, y * 4, i, 4) - 0.5) * 0.5)
    pit = smooth(0.34, 0.05, ragged(x, y, i, 4.0, 0.3))
    height = -pit * 0.14 + np.exp(-((r - 0.33) / 0.08) ** 2) * (fine - 0.4) * 0.22
    c = blank(x.shape[0], (0.09, 0.08, 0.07))
    tone = (0.5 + fine)[..., None]
    paint(c, np.float32((0.085, 0.072, 0.06)) * tone, soot * (0.45 + fine * 0.8) * 0.95)
    paint(c, (0.028, 0.025, 0.022), smooth(0.5, 0.08, ragged(x, y, i + 3, 5.0, 0.4)) * 0.9)
    paint(c, (0.17, 0.14, 0.11), smooth(0.56, 0.68, fine) * soot * pit * 0.7)
    paint(c, (0.02, 0.018, 0.016), cracks(x, y, rng, 9, 0.18, 0.8, 0.018) * 0.8)
    for k in range(130):
        a = rng.random() * 6.283; far = abs(rng.normal(0.4, 0.25)); s = 0.006 + rng.random() ** 3 * 0.032
        d = np.hypot(x - far * np.cos(a), y - far * np.sin(a))
        m = smooth(s, s * 0.5, d) * smooth(1.0, 0.8, r)
        g = rng.uniform(0.05, 0.42)
        paint(c, (g, g * 0.92, g * 0.82), m)
        height += np.sqrt(np.clip(1 - (d / s) ** 2, 0, 1)) * s
    return c, height, np.zeros_like(x)


def finish(made, size, deep):
    """Returns the colour picture and the normal picture (x, y, shine) at the final size."""
    c, height, shine = made
    n = c.shape[0]
    x, y = coords(n)
    edge = smooth(1.0, 0.86, np.maximum(np.abs(x), np.abs(y)))
    c[..., 3] *= edge
    height = height * edge
    # A touch of shade in the hollows, which the sun's angle alone does not give.
    c[..., :3] *= np.clip(1 + height * 0.9, 0.6, 1.08)[..., None]
    cell = 2.0 / n
    drow, dcol = np.gradient(height, cell)
    nx = -dcol * deep; ny = drow * deep
    length = np.sqrt(nx * nx + ny * ny + 1)
    normal = np.dstack([nx / length * 0.5 + 0.5, ny / length * 0.5 + 0.5, shine, np.ones_like(nx)])
    k = n // size
    a = shrink(c[..., 3:], k)
    rgb = shrink(c[..., :3] * c[..., 3:], k) / np.maximum(a, 1e-4)
    rgb = np.where(a > 0.004, rgb, shrink(c[..., :3], k))
    return np.dstack([rgb, a]), shrink(normal, k)


def marks():
    colour = np.zeros((1024, 1024, 4), np.float32)
    normal = np.zeros((1024, 1024, 4), np.float32)
    colour[..., :3] = 0.3; normal[..., :2] = 0.5; normal[..., 3] = 1
    x, y = coords(256)
    for kind, make in enumerate((concrete, painted_steel, thin_steel, wood, dirt)):
        for v in range(4):
            row, col = divmod(kind * 4 + v, 8)
            c, nm = finish(make(v, x, y), 128, 1.0)
            colour[row * 128:(row + 1) * 128, col * 128:(col + 1) * 128] = c
            normal[row * 128:(row + 1) * 128, col * 128:(col + 1) * 128] = nm
    xx, yy = coords(512)
    for v in range(4):
        c, nm = finish(scorch(v, xx, yy), 256, 1.0)
        colour[512:768, v * 256:(v + 1) * 256] = c
        normal[512:768, v * 256:(v + 1) * 256] = nm
    png("marks.png", colour)
    png("marks_n.png", normal[..., :3])


# ------------------------------------------------------------------ hurt edges

def hurt():
    """Out-of-focus red drops round the screen edges. Alpha is the cover."""
    w, h = 480, 270
    x, y = np.meshgrid((np.arange(w) + 0.5) / w * 2 - 1, (np.arange(h) + 0.5) / h * 2 - 1)
    rng = np.random.default_rng(17)
    img = np.zeros((h, w, 4), np.float32)
    img[..., 0] = 0.45
    placed = 0
    while placed < 170:
        p = rng.uniform(-1.05, 1.05, 2)
        out = max(abs(p[0]), abs(p[1]) * 1.05)
        if out < 0.66 or rng.random() > (out - 0.55) * 2.2:
            continue
        placed += 1
        s = 0.008 + rng.random() ** 3 * 0.11
        soft = rng.uniform(0.25, 0.8)
        d = np.hypot((x - p[0]) * w / h, y - p[1] + (fbm(x * 9 + placed, y * 9, 0.5, 2) - 0.5) * s * 0.8)
        m = smooth(s * (1 + soft), s * (1 - soft), d) * rng.uniform(0.3, 0.85)
        bright = rng.uniform(0.3, 0.85)
        col = np.float32((bright, bright * rng.uniform(0.08, 0.3), bright * 0.05))
        img[..., :3] = img[..., :3] * (1 - m[..., None]) + col * m[..., None]
        img[..., 3] = m + img[..., 3] * (1 - m)
    # A soft bloody shade closing in from the corners.
    shade = smooth(0.6, 1.35, np.hypot(x, y) + (fbm(x * 3, y * 3, 4.0, 4) - 0.5) * 0.6) * 0.75
    under = shade * (1 - img[..., 3])
    total = img[..., 3] + under
    img[..., :3] = (img[..., :3] * img[..., 3:] + np.float32((0.22, 0.012, 0.008)) * under[..., None]) / np.maximum(total, 1e-4)[..., None]
    img[..., 3] = total
    png("hurt_edges.png", img)


part = ARGS[0] if ARGS else "all"
for name, job in (("muzzle", muzzle), ("marks", marks), ("hurt", hurt)):
    if part in (name, "all"):
        job()
