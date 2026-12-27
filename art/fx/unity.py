# Makes the game's fire and smoke sheets from the CC0 simulations by Unity Labs Paris
# (downloads/unity-vfx, see its README.txt), with motion pictures worked out here. Run:
#   blender -b --factory-startup -t 2 -P art/fx/unity.py -- blast
#   blender -b --factory-startup -t 2 -P art/fx/unity.py -- loops
# Channels of the sheets: R = sunlight on the smoke, G = sky light, B = heat, A = cover.
# blast.png is 8 x 8 cells: 32 frames of a fireball, then 32 of a lumpy smoky burst.
# blast_flow.png holds, for each of those, where its pixels move by the next frame (R right,
# G down, 0.5 still, 1 = a sixteenth of a cell), so that slow motion flows without ghosts.
# loops.png is 16 x 8 cells of 1:2: two standing flames, then a rising column of thin smoke.
import os, sys
import numpy as np
import bpy
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import *

SOURCE = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "downloads", "unity-vfx"))
if not os.path.isdir(SOURCE):
    # A working copy under build/crews: the downloads sit beside the main project.
    SOURCE = "C:/projects/BattleGrounds/downloads/unity-vfx"


def load(path):
    """A picture as rows from the top x columns x RGBA, values as stored (sRGB)."""
    image = bpy.data.images.load(path, check_existing=False)
    w, h = image.size
    pixels = np.empty(w * h * 4, np.float32)
    image.pixels.foreach_get(pixels)
    bpy.data.images.remove(image)
    return pixels.reshape(h, w, 4)[::-1].copy()


def frame(name, number):
    return load("%s/sequences/%s/%s-frame%03d.tga" % (SOURCE, name, name.lower().replace("hd", "HD"), number))


def linear(c):
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


def area_matrix(n_in, n_out, lo, hi):
    """Weights that average the input span lo..hi (in pixels, may leave the picture) down to n_out."""
    m = np.zeros((n_out, n_in), np.float32)
    step = (hi - lo) / n_out
    for i in range(n_out):
        a, b = lo + i * step, lo + (i + 1) * step
        for j in range(max(int(np.floor(a)), 0), min(int(np.ceil(b)), n_in)):
            m[i, j] = max(min(b, j + 1) - max(a, j), 0) / step
    return m


def resample(img, rows, cols):
    """img (h x w x c) through the two weight matrices."""
    return np.stack([rows @ img[:, :, c] @ cols.T for c in range(img.shape[2])], axis=2)


def box(a, r):
    """Mean over a (2r+1) square, edges held."""
    for axis in (0, 1):
        pad = [(0, 0)] * a.ndim
        pad[axis] = (r + 1, r)
        c = np.cumsum(np.pad(a, pad, mode="edge"), axis=axis, dtype=np.float64)
        n = a.shape[axis]
        hi = np.take(c, range(2 * r + 1, 2 * r + 1 + n), axis=axis)
        lo = np.take(c, range(0, n), axis=axis)
        a = ((hi - lo) / (2 * r + 1)).astype(np.float32)
    return a


def fill(value, cover):
    """Where nothing covers, take the value of what is near, so small mip levels keep no fringe."""
    out = value.copy()
    have = cover > 0.03
    for r in (3, 9, 27):
        w = box(cover * have, r)
        near = box(value * cover * have, r) / np.maximum(w, 1e-6)
        take = ~have & (w > 1e-5)
        out[take] = near[take]
        have = have | take
        cover = np.where(take, 0.5, cover)
    out[~have] = 0.5
    return out


def sample(a, x, y):
    h, w = a.shape
    x = np.clip(x, 0, w - 1.001); y = np.clip(y, 0, h - 1.001)
    ix = x.astype(np.int32); iy = y.astype(np.int32)
    fx = x - ix; fy = y - iy
    top = a[iy, ix] * (1 - fx) + a[iy, ix + 1] * fx
    low = a[iy + 1, ix] * (1 - fx) + a[iy + 1, ix + 1] * fx
    return top * (1 - fy) + low * fy


def flow(a, b):
    """Where each pixel of a is found in b (Lucas and Kanade, coarse to fine)."""
    pyramid = [(a, b)]
    for i in range(4):
        a, b = shrink(a[:, :, None], 2)[:, :, 0], shrink(b[:, :, None], 2)[:, :, 0]
        pyramid.append((a, b))
    u = np.zeros_like(a); v = np.zeros_like(a)
    for a, b in pyramid[::-1]:
        h, w = a.shape
        if u.shape != a.shape:
            u = np.repeat(np.repeat(u, 2, 0), 2, 1) * 2
            v = np.repeat(np.repeat(v, 2, 0), 2, 1) * 2
        y, x = np.mgrid[0:h, 0:w].astype(np.float32)
        for i in range(4):
            warped = sample(b, x + u, y + v)
            gy, gx = np.gradient((warped + a) * 0.5)
            dt = warped - a
            xx = box(gx * gx, 4) + 2e-4; yy = box(gy * gy, 4) + 2e-4; xy = box(gx * gy, 4)
            xt = box(gx * dt, 4); yt = box(gy * dt, 4)
            det = xx * yy - xy * xy
            u -= np.clip((yy * xt - xy * yt) / det, -2, 2)
            v -= np.clip((xx * yt - xy * xt) / det, -2, 2)
            u = box(u, 3); v = box(v, 3)
    return u, v


def channels(colour, cover, sun, heat):
    """One cell's four channels from its parts."""
    r = fill(np.clip(sun, 0, 1), cover)
    g = np.clip(0.95 - 0.55 * box(cover, 9) + 0.35 * box(r, 3), 0, 1)
    return np.dstack([r, g, np.clip(heat, 0, 1) * np.clip(cover * 8, 0, 1), cover])


def square_crop(name, numbers, pad=1.04):
    """The smallest square that holds every one of these frames."""
    lo_x = lo_y = 10 ** 6; hi_x = hi_y = 0
    for n in numbers:
        a = frame(name, n)[:, :, 3]
        ys = np.nonzero(a.max(axis=1) > 0.06)[0]; xs = np.nonzero(a.max(axis=0) > 0.06)[0]
        if len(ys):
            lo_y = min(lo_y, ys[0]); hi_y = max(hi_y, ys[-1]); lo_x = min(lo_x, xs[0]); hi_x = max(hi_x, xs[-1])
    half = max(hi_x - lo_x, hi_y - lo_y) * 0.5 * pad
    cx = (lo_x + hi_x) * 0.5; cy = (lo_y + hi_y) * 0.5
    print(name, "crop", cx, cy, half)
    return cx - half, cy - half, cx + half, cy + half


def burst(name, first, last, power, lit=None):
    """32 cells of one burst, more of them early on. lit: the same burst with outside light and no
    fire, which says how the sun falls on it."""
    numbers = [int(round(first + (last - first) * (i / 31.0) ** power)) for i in range(32)]
    x0, y0, x1, y1 = square_crop(name, numbers[::3] + [numbers[-1]])
    cells = []
    for n in numbers:
        img = frame(name, n)
        h, w = img.shape[:2]
        rows = area_matrix(h, 256, y0, y1); cols = area_matrix(w, 256, x0, x1)
        a = img[:, :, 3:4]
        small = resample(np.concatenate([linear(img[:, :, :3]) * a, a], axis=2), rows, cols)
        cover = np.clip(small[:, :, 3], 0, 1)
        colour = small[:, :, :3] / np.maximum(cover, 1e-4)[:, :, None]
        lum = colour @ np.array([0.25, 0.65, 0.1], np.float32)
        warm = np.maximum(colour[:, :, 0] - colour[:, :, 2] - 0.012, (lum - 0.3) * 0.8)
        heat = np.clip(lum, 0, 1) ** 0.42 * smooth(0.004, 0.09, warm)
        if lit is None:
            # Its own smoke is lit a little by the simulation: stretched, that is the sun's side.
            sun = np.clip(lum, 0, 1) ** 0.42 * 1.9
            sun = np.where(heat > 0.25, 0.3, sun)
        else:
            other = frame(lit, n)
            oa = other[:, :, 3:4]
            os_ = resample(np.concatenate([other[:, :, :3] * oa, oa], axis=2), rows, cols)
            sun = (os_[:, :, :3] / np.maximum(os_[:, :, 3], 1e-4)[:, :, None]).mean(axis=2) * 1.5
        edge = np.minimum(np.arange(256), np.arange(256)[::-1]).astype(np.float32)
        border = smooth(0.0, 5.0, edge)
        cells.append(channels(colour, cover * border[:, None] * border[None, :], sun, heat))
    return cells


def motion(cells):
    """For each cell the way to the next, as a 128 pixel picture."""
    out = []
    for i, c in enumerate(cells):
        d = cells[min(i + 1, len(cells) - 1)]
        a = c[:, :, 3] * (0.35 + 0.5 * c[:, :, 0] + 0.6 * c[:, :, 2])
        b = d[:, :, 3] * (0.35 + 0.5 * d[:, :, 0] + 0.6 * d[:, :, 2])
        u, v = flow(a, b)
        weight = box(np.maximum(c[:, :, 3], d[:, :, 3]), 6) + 1e-3
        u = box(u * weight, 6) / box(weight, 6); v = box(v * weight, 6) / box(weight, 6)
        rg = np.dstack([0.5 + u / 256.0 * 8.0, 0.5 + v / 256.0 * 8.0, np.full(u.shape, 0.5), np.ones(u.shape)])
        out.append(shrink(np.clip(rg, 0, 1), 2))
    return out


def blast():
    cells = burst("Explosion02HD", 5, 96, 1.7)
    cells += burst("Explosion01", 8, 100, 1.55, "Explosion01-light-nofire")
    sheet = np.zeros((2048, 2048, 4), np.float32)
    moves = np.zeros((1024, 1024, 4), np.float32)
    for first in (0, 32):
        for i, m in enumerate(motion(cells[first:first + 32])):
            row, col = divmod(first + i, 8)
            moves[row * 128:(row + 1) * 128, col * 128:(col + 1) * 128] = m
    for i, c in enumerate(cells):
        row, col = divmod(i, 8)
        sheet[row * 256:(row + 1) * 256, col * 256:(col + 1) * 256] = c
    png("blast.png", sheet)
    png("blast_flow.png", moves[:, :, :3])


def sheet_cells(name, cols, rows):
    img = load("%s/sheets/%s_%dx%d.tga" % (SOURCE, name, cols, rows))
    h, w = img.shape[0] // rows, img.shape[1] // cols
    return [img[r * h:(r + 1) * h, c * w:(c + 1) * w] for r in range(rows) for c in range(cols)]


def fit(img, h=256, w=128):
    rows = area_matrix(img.shape[0], h, 0, img.shape[0]); cols = area_matrix(img.shape[1], w, 0, img.shape[1])
    a = img[:, :, 3:4]
    small = resample(np.concatenate([linear(img[:, :, :3]) * a, a], axis=2), rows, cols)
    cover = np.clip(small[:, :, 3], 0, 1)
    return small[:, :, :3] / np.maximum(cover, 1e-4)[:, :, None], cover


def flames(name, count, step):
    """A standing flame that loops: heat from its own temperature sheet."""
    colour = sheet_cells(name, 16, 4)
    hot = sheet_cells(name + "-temperature", 16, 4) if os.path.exists("%s/sheets/%s-temperature_16x4.tga" % (SOURCE, name)) else None
    out = []
    for i in range(count):
        n = int(i * step) % 64
        rgb, cover = fit(colour[n])
        lum = rgb @ np.array([0.25, 0.65, 0.1], np.float32)
        heat = np.clip(lum, 0, 1) ** 0.42
        if hot is not None:
            t, _ = fit(np.dstack([hot[n][:, :, :3], np.ones(hot[n].shape[:2], np.float32)]))
            heat = np.clip(heat * 0.6 + np.clip(t[:, :, 0], 0, 1) ** 0.5 * 0.45, 0, 1) * smooth(0.0, 0.03, lum)
        out.append(channels(rgb, cover, np.full(lum.shape, 0.35), heat))
    return out


def loops():
    sheet = np.zeros((2048, 2048, 4), np.float32)
    cells = flames("Flame02", 32, 2) + flames("Flame03", 32, 2)
    column = sheet_cells("DiscSmoke01", 16, 4)
    for i in range(64):
        rgb, cover = fit(column[i])
        lum = rgb @ np.array([0.25, 0.65, 0.1], np.float32)
        # The flat disc it rises from is left out of the picture.
        cover = cover * smooth(0.985, 0.9, (np.arange(256) + 0.5) / 256.0)[:, None]
        cells.append(channels(rgb, cover, np.clip(lum, 0, 1) ** 0.45 * 1.6, np.zeros(lum.shape)))
    for i, c in enumerate(cells):
        row, col = divmod(i, 16)
        sheet[row * 256:(row + 1) * 256, col * 128:(col + 1) * 128] = c
    png("loops.png", sheet)


{"blast": blast, "loops": loops}[ARGS[0]]()
