# Volume-renders the smoke, dust and fire sprite sheets from shaped noise, lit from
# above-left with self-shadow. Run (each part takes about a minute):
#   blender -b --factory-startup -t 3 -P art/fx/smoke.py -- sprites
#   blender -b --factory-startup -t 3 -P art/fx/smoke.py -- fire
# Channels: R = sunlight reaching the smoke, G = sky light, B = heat, A = cover.
import os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import *


def grid(n, nz):
    ax = ((np.arange(n) + 0.5) / n * 2 - 1).astype(np.float32)
    az = ((np.arange(nz) + 0.5) / nz * 2 - 1).astype(np.float32)
    # Arrays are (rows from the top, columns, depth with 0 furthest from the eye).
    y, x, z = np.meshgrid(-ax, ax, az, indexing="ij")
    return x, y, z


def shift(a, dx, dz):
    """Slide a (columns, depth) slice by part of a cell, taking from outside as empty."""
    for axis, d in ((0, dx), (1, dz)):
        whole = int(np.floor(d)); part = d - whole
        out = np.zeros_like(a)
        for off, w in ((whole, 1 - part), (whole + 1, part)):
            if w <= 0:
                continue
            src = [slice(None), slice(None)]; dst = [slice(None), slice(None)]
            n = a.shape[axis]
            src[axis] = slice(max(off, 0), n + min(off, 0))
            dst[axis] = slice(max(-off, 0), n - max(off, 0))
            out[tuple(dst)] += a[tuple(src)] * w
        a = out
    return a


def render(d, heat, k_eye, k_sun, k_sky):
    """Light the density d and look along the depth axis."""
    rows, cols, depth = d.shape
    step = 2.0 / rows
    sun = np.zeros_like(d); sky = np.zeros_like(d)
    acc = np.zeros((cols, depth), np.float32); acc_sky = acc.copy()
    # Sun from above, left and in front: each row looks one row up, left and nearer.
    dx = -0.6; dz = 0.55 * depth / cols
    length = np.sqrt(1 + 0.6 ** 2 + 0.55 ** 2) * step
    for r in range(rows):
        sun[r] = acc + d[r] * 0.5 * length
        sky[r] = acc_sky + d[r] * 0.5 * step
        acc = shift(sun[r] + d[r] * 0.5 * length, dx, dz)
        acc_sky = acc_sky + d[r] * step
    zstep = 2.0 / depth
    a = 1 - np.exp(-d * k_eye * zstep)
    through = np.ones((rows, cols), np.float32)
    out = np.zeros((rows, cols, 3), np.float32)
    lit_sun = 0.92 * np.exp(-sun * k_sun) + 0.08
    # A little light bounces inside, so the shaded side is not dead.
    lit_sun = lit_sun * 0.85 + 0.15 * np.exp(-sun * k_sun * 0.25)
    lit_sky = 0.3 + 0.7 * np.exp(-sky * k_sky)
    for i in range(depth - 1, -1, -1):
        w = through * a[:, :, i]
        out[:, :, 0] += w * lit_sun[:, :, i]
        out[:, :, 1] += w * lit_sky[:, :, i]
        if heat is not None:
            out[:, :, 2] += w * heat[:, :, i]
        through = through * (1 - a[:, :, i])
    alpha = 1 - through
    out /= np.maximum(alpha, 1e-4)[:, :, None]
    # Empty places keep a mid grey so the smaller mip levels do not go dark at the edges.
    empty = alpha < 0.01
    out[empty, 0] = 0.6; out[empty, 1] = 0.7; out[empty, 2] = 0.0
    edge = np.minimum(np.arange(rows), np.arange(rows)[::-1])
    border = smooth(0.0, rows * 0.05, edge.astype(np.float32))
    alpha = alpha * border[:, None] * border[None, :]
    return np.dstack([out, alpha])


def blobs(x, y, z, centres, radii):
    """Signed depth inside a cluster of balls: above zero is inside."""
    best = np.full(x.shape, -9.0, np.float32)
    for c, r in zip(centres, radii):
        dist = np.sqrt((x - c[0]) ** 2 + (y - c[1]) ** 2 + (z - c[2]) ** 2)
        best = np.maximum(best, 1 - dist / r)
    return best


def warped(x, y, z, scale, amount, t, seed):
    wx = fbm(x * scale + seed, y * scale, z * scale + t, 2) - 0.5
    wy = fbm(x * scale, y * scale + seed + 9, z * scale - t, 2) - 0.5
    wz = fbm(x * scale + 4, y * scale - t, z * scale + seed, 2) - 0.5
    return x + wx * amount, y + wy * amount, z + wz * amount


def cluster(rng, count, spread, small, big):
    c = rng.normal(0, 1, (count, 3)); c /= np.linalg.norm(c, axis=1)[:, None]
    c *= rng.random((count, 1)) ** 0.5 * spread
    return c.astype(np.float32), rng.uniform(small, big, count).astype(np.float32)


def puff_frame(x, y, z, f, seed, centres, radii, ragged, dense):
    t = f / 15.0
    grow = 0.55 + 0.45 * (1 - (1 - t) ** 2)
    px, py, pz = warped(x / grow, y / grow, z / grow, 2.2, 0.35, t * 0.8, seed)
    body = blobs(px, py, pz, centres, radii)
    n = fbm(px * 3.4 + seed, py * 3.4 - t * 0.5, pz * 3.4, 5, 0.58, billow=True)
    fine = fbm(px * 9 + seed, py * 9, pz * 9 + t, 3)
    v = body + (n - 0.33) * ragged + (fine - 0.5) * 0.35
    # It tears apart as it ages.
    holes = fbm(px * 2.0 - seed, py * 2.0, pz * 2.0 + t * 0.6, 3)
    v -= smooth(0.25, 1.0, t) * (holes - 0.30) * 1.1
    d = smooth(0.02, 0.32, v) * (0.55 + fine * 0.9) * dense * (1 - 0.55 * t)
    return d * smooth(1.0, 0.86, np.sqrt(x * x + y * y + z * z))


def burst_frame(x, y, z, f, seed, jets, width, rise, dense, clumpy):
    """A spurt thrown upward from the bottom middle of the picture."""
    t = f / 15.0
    go = 1 - (1 - min(t * 1.15, 1.0)) ** 3
    px, py, pz = warped(x, y, z, 3.0, 0.16 + 0.12 * t, t, seed)
    py = py + 0.86
    v = np.full(x.shape, -9.0, np.float32)
    for dx, dz, length, thick in jets:
        for i in range(6):
            s = (i + 1) / 6.0
            h = s * length * rise * go
            c = (dx * h * width, h - 0.22 * (s * t) ** 2 * 2.0, dz * h * width)
            r = thick * (0.45 + s * 0.8) * (0.35 + 0.65 * go) * (1 + 0.6 * t)
            dist = np.sqrt((px - c[0]) ** 2 + (py - c[1]) ** 2 + (pz - c[2]) ** 2)
            v = np.maximum(v, 1 - dist / r - 0.18 * (1 - s))
    grain = fbm(px * clumpy + seed, (py - go * 0.8) * clumpy * 0.7, pz * clumpy, 4, 0.62)
    v = v + (grain - 0.52) * 1.9
    v -= smooth(0.2, 1.0, t) * (fbm(px * 2.5, py * 2.5 - t, pz * 2.5 + seed, 3) - 0.34) * 1.3
    d = smooth(0.05, 0.3, v) * (0.4 + grain) * dense * (1 - 0.6 * t)
    return d * smooth(1.0, 0.9, np.maximum(np.abs(x), np.abs(y)))


def wisp_frame(x, y, z, f, seed):
    """A thin thread of gun smoke that curls and breaks up."""
    t = f / 15.0
    px, py, pz = warped(x, y, z, 2.0, 0.55 + 0.3 * t, t * 1.2, seed)
    bend = 0.3 * np.sin(py * 3.1 + seed + t * 2.0) * (0.3 + (py + 1) * 0.4)
    bend2 = 0.2 * np.cos(py * 4.3 + seed * 2 - t * 1.5)
    thick = 0.07 + 0.09 * (py + 1) * 0.5 + 0.14 * t
    v = 1 - np.sqrt((px - bend) ** 2 + (pz - bend2) ** 2) / thick
    n = fbm(px * 6, (py - t) * 4 + seed, pz * 6, 4, 0.6)
    v = v + (n - 0.5) * 2.2
    v2 = 1 - np.sqrt((px + bend2 * 0.8) ** 2 + (pz + bend * 0.5) ** 2) / (thick * 0.7) + (n - 0.55) * 2.6
    v = np.maximum(v, v2 - 0.2)
    d = smooth(0.0, 0.7, v) * (0.4 + n) * (1 - 0.5 * t)
    return d * smooth(0.98, 0.6, np.abs(py)) * smooth(1.0, 0.8, np.abs(x))


def static_cells(n):
    """The plain shapes: glow, streak, hot bursts and solid crumbs."""
    ax = (np.arange(n) + 0.5) / n * 2 - 1
    x, y = np.meshgrid(ax, -ax)
    r = np.sqrt(x * x + y * y); ang = np.arctan2(y, x)

    def cell(a, light=None, sky=None):
        out = np.ones((n, n, 4), np.float32)
        out[:, :, 2] = 0
        if light is not None:
            out[:, :, 0] = light; out[:, :, 1] = sky
        out[:, :, 3] = np.clip(a, 0, 1) * smooth(1.0, 0.92, np.maximum(np.abs(x), np.abs(y)))
        return out
    cells = [cell(np.clip(1 - r, 0, 1) ** 2.2),
             cell(np.exp(-(x / 0.22) ** 2) * np.clip(1 - np.abs(y), 0, 1) ** 0.5 * (0.45 + 0.55 * smooth(-1, 0.8, y)))]
    # Impact flashes: a hot knot with a few short uneven tongues.
    for i in range(4):
        rng = np.random.default_rng(40 + i)
        a = np.exp(-(r / 0.16) ** 2) * 1.2
        for k in range(rng.integers(4, 8)):
            th = rng.random() * 6.283; long = rng.uniform(0.35, 0.9); wide = rng.uniform(0.04, 0.1)
            along = x * np.cos(th) + y * np.sin(th); side = -x * np.sin(th) + y * np.cos(th)
            u = np.clip(along / long, 0, 1)
            a += np.where(along > 0, np.exp(-(side / (wide * (1.05 - u))) ** 2) * (1 - u), 0)
        a *= 0.55 + 0.9 * fbm(x * 7 + i * 9, y * 7, i, 3)
        cells.append(cell(a + np.clip(1 - r, 0, 1) ** 3 * 0.35))
    # Crumbs: angular lumps lit from above-left.
    for i in range(6):
        rng = np.random.default_rng(70 + i)
        normals = rng.random(7) * 6.283
        normals.sort()
        edge = np.full(x.shape, -9.0)
        for th in normals:
            edge = np.maximum(edge, (x * np.cos(th) + y * np.sin(th)) / rng.uniform(0.3, 0.62))
        for k in range(3):
            th = k * 2.094 + rng.random()
            edge = np.maximum(edge, (x * np.cos(th) + y * np.sin(th)) / 0.62)
        face = noise(x * 2.3 + i * 7, y * 2.3, 3.0)
        light = np.clip(0.55 + (-x * 0.6 + y * 0.75) * 0.7 + (face > 0.5) * 0.25 - 0.1, 0.12, 1)
        cells.append(cell(smooth(1.05, 0.93, edge + (fbm(x * 6, y * 6, i, 3) - 0.5) * 0.5), light, light * 0.6 + 0.3))
    # A scatter of grit and a long splinter.
    for i in range(4):
        rng = np.random.default_rng(80 + i)
        a = np.zeros_like(x); light = np.full(x.shape, 0.6)
        for k in range(46):
            c = rng.normal(0, 0.33, 2); size = 0.015 + rng.random() ** 3 * 0.07
            m = smooth(size, size * 0.6, np.hypot(x - c[0], (y - c[1]) * rng.uniform(0.6, 1.6)))
            light = np.where(m > a, np.clip(0.4 + rng.random() * 0.5 + (y - c[1]) / size * 0.25, 0.1, 1), light)
            a = np.maximum(a, m)
        cells.append(cell(a, light, light * 0.5 + 0.3))
    return cells


def sprites():
    n = 128
    x, y, z = grid(n, 56)
    sheet = np.zeros((8 * n, 16 * n, 4), np.float32)
    sheet[..., 0] = 0.6; sheet[..., 1] = 0.7

    def put(row, col, img):
        sheet[row * n:(row + 1) * n, col * n:(col + 1) * n] = img

    for row, seed, count, spread, ragged, dense in ((0, 3, 9, 0.42, 1.25, 1.0), (1, 21, 7, 0.5, 1.6, 0.8), (5, 57, 14, 0.46, 0.95, 1.5)):
        rng = np.random.default_rng(seed)
        centres, radii = cluster(rng, count, spread, 0.26, 0.48)
        for f in range(16):
            d = puff_frame(x, y, z, f, seed, centres, radii, ragged, dense)
            put(row, f, render(d, None, 5.5, 4.0, 2.2))
    for f in range(16):
        put(2, f, render(wisp_frame(x, y, z, f, 5), None, 7.0, 2.0, 1.0))
    # Concrete: several sharp pale jets. Dirt: a taller, clumpier column.
    for row, seed, count, width, rise, dense, clumpy, lean in ((3, 7, 7, 0.75, 1.55, 1.0, 9.0, 0.8), (4, 13, 5, 0.38, 1.72, 1.7, 8.0, 0.55)):
        rng = np.random.default_rng(seed)
        jets = [(rng.uniform(-lean, lean), rng.uniform(-lean, lean), rng.uniform(0.55, 1.0), rng.uniform(0.09, 0.17)) for i in range(count)]
        jets.append((0.0, 0.0, 0.45, 0.26))
        for f in range(16):
            put(row, f, render(burst_frame(x, y, z, f, seed, jets, width, rise, dense, clumpy), None, 8.0, 4.0, 2.0))
    # A second, lower burst in the grit row.
    rng = np.random.default_rng(31)
    jets = [(rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(0.4, 0.9), rng.uniform(0.07, 0.12)) for i in range(9)]
    for f in range(16):
        put(6, f, render(burst_frame(x, y, z, f, 31, jets, 1.0, 1.5, 1.2, 12.0), None, 9.0, 3.0, 2.0))
    for i, img in enumerate(static_cells(n)):
        put(7, i, img)
    png("sprites.png", sheet)


def fire():
    """A fireball that rolls up, boils and turns to black smoke: 48 frames."""
    n = 160
    x, y, z = grid(n, 72)
    sheet = np.zeros((6 * n, 8 * n, 4), np.float32)
    rng = np.random.default_rng(11)
    centres, radii = cluster(rng, 16, 0.55, 0.2, 0.42)
    for f in range(48):
        t = f / 47.0
        grow = 0.34 + 0.66 * (1 - (1 - t) ** 3)
        lift = 0.14 * t - 0.08
        # The ball turns itself inside out: the middle rises, the sides roll under.
        r = np.sqrt(x * x + z * z) + 1e-3
        swirl = t * 2.2 * np.exp(-((r / grow - 0.5) ** 2) * 6)
        yy = (y - lift) / grow
        sx, sz = x / grow, z / grow
        ry = yy - swirl * 0.16 * np.sign(0.5 - r / grow)
        px, py, pz = warped(sx, ry, sz, 2.6, 0.34, t * 1.4, 2)
        body = blobs(px, py, pz, centres, radii)
        n1 = fbm(px * 3.2, py * 3.2 - t * 2.2, pz * 3.2, 5, 0.6, billow=True)
        fine = fbm(px * 8, py * 8 - t * 4, pz * 8, 3)
        v = body + (n1 - 0.34) * 1.5 + (fine - 0.5) * 0.3
        v -= smooth(0.55, 1.0, t) * (fbm(px * 2.0, py * 2.0 - t, pz * 2.0, 3) - 0.34) * 1.3
        d = smooth(0.02, 0.2, v) * (0.7 + fine * 0.7) * (2.4 - 1.5 * t)
        d *= smooth(1.0, 0.88, np.sqrt(x * x + y * y + z * z))
        # Heat hides in the creases between the lumps and dies from the outside in.
        hot = fbm(px * 2.8 + 8, py * 2.8 - t * 3.0, pz * 2.8, 4, 0.6, billow=True)
        heat = smooth(0.46, 0.10, hot) * 1.1 + smooth(0.2, 0.9, v) * 0.55
        heat = np.clip(heat * (1.35 - smooth(0.05, 0.75, t) * 1.35) + 0.6 * smooth(0.16, 0.0, t), 0, 1)
        img = render(d, heat, 6.5, 4.5, 2.0)
        row, col = divmod(f, 8)
        sheet[row * n:(row + 1) * n, col * n:(col + 1) * n] = img
    png("fire.png", sheet)


{"sprites": sprites, "fire": fire}[ARGS[0]]()
