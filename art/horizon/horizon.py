"""The far view of Drydock, cut out of a photograph of a harbour (Poly Haven, CC0,
"simons_town_harbour"): hills, houses, sheds, boats and masts all round, with the sky cut away.

blender -b --factory-startup -P art/horizon/horizon.py -- <panorama.exr> <out folder>

Writes four pictures, far0.png to far3.png, a quarter of the way round each. The statue, the lamp
post, the people and the chains of the quay it was taken from are painted out, and the strong
midday colours are brought into a hazy early morning. game/maps/drydock/drydock_far.gd hangs them.
"""
import sys
import bpy
import numpy as np

SOURCE, OUT = sys.argv[sys.argv.index("--") + 1:][:2]
# The rows of the 8192 x 4096 panorama that hold anything: top, the eye's horizon, bottom.
FIRST, HORIZON, LAST = 1511, 2048, 2130
W = 8192
H = LAST - FIRST
# In the rows of this strip:
EYE = HORIZON - FIRST


def load():
    image = bpy.data.images.load(SOURCE)
    w, h = image.size
    pixels = np.empty(w * h * 4, np.float32)
    image.pixels.foreach_get(pixels)
    return pixels.reshape(h, w, 4)[::-1, :, :3][FIRST:LAST].copy()


def save(name, rgb, alpha):
    h, w = alpha.shape
    image = bpy.data.images.new(name, w, h, alpha=True)
    buf = np.empty((h, w, 4), np.float32)
    buf[..., :3] = rgb[::-1]
    buf[..., 3] = alpha[::-1]
    image.pixels.foreach_set(buf.ravel())
    image.filepath_raw = OUT + "/" + name
    image.file_format = "PNG"
    image.save()


# The skyline, traced by hand on the four quarters (x in the quarter, row counted from
# panorama row 1411); the exact edge is then looked for close by.
TRACED = [
    [0, 335, 60, 320, 200, 250, 330, 170, 410, 140, 470, 118, 510, 126, 640, 150, 740, 195, 800, 210, 1000, 228, 1150, 240,
     1250, 262, 1430, 265, 1500, 272, 1600, 265, 1780, 263, 1860, 275, 1950, 290],
    [0, 312, 50, 325, 200, 362, 250, 375, 300, 378, 340, 370, 420, 372, 580, 403, 650, 410, 700, 405, 760, 425, 870, 443,
     900, 432, 960, 368, 990, 360, 1040, 365, 1160, 395, 1200, 398, 1320, 440, 1380, 458, 1500, 475, 1700, 482, 1800, 497,
     1850, 494, 1960, 512, 2000, 503],
    [0, 506, 100, 525, 170, 532, 250, 567, 340, 550, 520, 547, 625, 580, 725, 575, 800, 562, 845, 560, 880, 576, 920, 606,
     975, 628, 1520, 628, 1540, 634],
    [0, 626, 100, 616, 170, 600, 400, 595, 560, 575, 700, 612, 780, 592, 850, 575, 920, 540, 980, 545, 1080, 590, 1100, 565,
     1180, 560, 1350, 550, 1450, 550, 1560, 510, 1650, 485, 1750, 462, 1840, 437, 1900, 415, 1950, 395, 2000, 370, 2047, 346],
]


def traced():
    xs, ys = [], []
    for q, points in enumerate(TRACED):
        for i in range(0, len(points), 2):
            xs.append(q * 2048 + points[i])
            ys.append(points[i + 1] - (FIRST - 1411))
    return np.interp(np.arange(W), xs, ys, period=W)


def shown(linear):
    return np.sqrt(np.clip(linear * 1.6, 0.0, 1.0))


def refine(strip, line):
    """The first row near the traced line that is clearly not sky, and stays so (a wire does not)."""
    seen = shown(strip)
    out = line.copy()
    for x in range(W):
        near = int(line[x])
        top = max(near - 16, 0)
        reference = seen[max(top - 8, 0):top + 1, x].mean(axis=0)
        differs = np.sqrt(((seen[top:near + 18, x] - reference) ** 2).sum(axis=1)) > 0.085
        for r in range(len(differs) - 5):
            if differs[r:r + 5].all():
                out[x] = top + r
                break
    # In the thin bright mist under the sun the trace itself is better.
    out[4096 + 560:4096 + 1500] = line[4096 + 560:4096 + 1500]
    # No saw teeth: the middle value of five neighbours.
    stack = np.stack([np.roll(out, k) for k in range(-2, 3)])
    return np.median(stack, axis=0)


def paint_wire(strip, x0, y0, x1, y1):
    """Take a thin wire out by blending what lies above and below it (rows as traced)."""
    for x in range(x0, x1):
        y = int(np.interp(x, [x0, x1], [y0, y1])) - (FIRST - 1411)
        if 7 <= y < H - 7:
            above, below = strip[y - 6, x % W].copy(), strip[y + 6, x % W].copy()
            for k in range(-5, 6):
                strip[y + k, x % W] = above + (below - above) * ((k + 6) / 12.0)


def patch_statue(strip, line):
    """The statue and two blue lamps stand in front of the first hill: paint it out. Above the
    town the slope beyond them is turned over left to right (its skyline runs on); below, another
    stretch of sheds and houses goes in, so that nothing is seen twice side by side."""
    first, last = 505, 1262
    source = strip.copy()
    source_line = line.copy()
    new_line = np.interp(np.arange(first, last), [first, 640, 800, 1000, 1150, last],
                         [line[first], line[first] + 24, line[first] + 72, line[first] + 96, line[first] + 112, line[last]])
    # The row where the slope ends and the town begins; below it nothing is stretched.
    keep = EYE - 110
    rows = np.arange(H, dtype=np.float32)
    town = np.clip((rows - (keep - 20)) / 40.0, 0.0, 1.0)[:, None]
    for i, x in enumerate(range(first, last)):
        from_x = 2 * last - x
        top, source_top = new_line[i], source_line[from_x]
        stretched = source_top + (rows - top) * (keep - source_top) / (keep - top)
        read = np.clip(np.where(rows < keep, stretched, rows), 0, H - 1)
        low = read.astype(int)
        mix = (read - low)[:, None]
        slope = source[low, from_x] * (1 - mix) + source[np.minimum(low + 1, H - 1), from_x] * mix
        column = slope * (1 - town) + source[:, 2048 + 160 + i] * town
        fade = min(1.0, (x - first + 1) / 40.0, (last - x) / 24.0)
        strip[:, x] = source[:, x] * (1 - fade) + column * fade
        line[x] = new_line[i] * fade + line[x] * (1 - fade)


def patch_shift(strip, line, first, last, shift):
    """Fill the columns first..last with the ones "shift" to their left."""
    source = strip.copy()
    for x in range(first, last):
        fade = min(1.0, (x - first + 1) / 16.0, (last - x) / 16.0)
        strip[:, x] = source[:, x] * (1 - fade) + source[:, x - shift] * fade
        line[x] = line[x - shift] * fade + line[x] * (1 - fade)


def masts(strip, line):
    """Alpha of what stands thin against the sky: the difference from the sky beside it,
    kept only where it goes on downwards."""
    light = shown(strip) @ np.array([0.3, 0.55, 0.15], np.float32)
    beside = np.median(np.stack([np.roll(light, k, axis=1) for k in range(-10, 11, 2)]), axis=0)
    found = np.clip((np.abs(light - beside) - 0.03) / 0.06, 0.0, 1.0)
    wide = np.maximum(np.maximum(found, np.roll(found, 1, axis=1)), np.roll(found, -1, axis=1))
    long_one = np.ones_like(found)
    for k in range(-6, 7):
        long_one = np.minimum(long_one, np.roll(wide, k, axis=0))
    grown = np.zeros_like(found)
    for k in range(-7, 8):
        grown = np.maximum(grown, np.roll(long_one, k, axis=0))
    found = np.minimum(found, grown)
    allow = np.zeros(W, np.float32)
    for first, last in [(2048 + 50, 2048 + 120), (4096 + 380, 6144 + 1190), (6144 + 1340, 6144 + 1700)]:
        allow[first:last] = 1.0
    rows = np.arange(H)[:, None]
    above = (rows < line[None, :]) & (rows > line[None, :] - 450)
    found = found * allow[None, :] * above
    # Nothing may float: keep only what hangs together down to the ground.
    ground = rows >= line[None, :]
    held = ground.copy()
    for _ in range(240):
        grown = held.copy()
        for k in range(1, 5):
            grown |= np.roll(held, -k, axis=0)
        grown |= np.roll(grown, 1, axis=1) | np.roll(grown, -1, axis=1)
        grown &= (found > 0.15) | ground
        if grown.sum() == held.sum():
            break
        held = grown
    return found * held


def blur(values, radius, axis):
    out = values
    for k in range(1, radius + 1):
        out = out + np.roll(values, k, axis=axis) + np.roll(values, -k, axis=axis)
    return out / (2 * radius + 1)


def morning(strip):
    """Bring the midday picture into a hazy early morning."""
    colour = strip * 2.3
    light = (colour @ np.array([0.25, 0.62, 0.13], np.float32))[..., None]
    colour = light + (colour - light) * 0.72
    # Low sun from one side: what is bright turns warm, what is dark stays cool.
    lit = np.clip((light - 0.08) / 0.3, 0.0, 1.0)
    colour *= (1 - lit) * np.array([0.95, 1.0, 1.08]) + lit * np.array([1.1, 1.0, 0.86])
    colour = colour / (1.0 + np.maximum(light - 0.55, 0.0) * 0.8)
    # Haze: more of it for the far shore, along the water and towards the sun.
    u = (np.arange(W, dtype=np.float32) / W)[None, :]
    elevation = ((EYE - np.arange(H, dtype=np.float32)) * 180.0 / 4096.0)[:, None]
    to_sun = np.clip(np.cos((u - 0.647) * 2 * np.pi), 0.0, 1.0) ** 2
    amount = np.interp(u[0], [0.0, 0.12, 0.25, 0.36, 0.45, 0.5, 0.53, 0.62, 0.75, 0.88, 1.0],
                       [0.14, 0.14, 0.14, 0.16, 0.24, 0.34, 0.38, 0.18, 0.18, 0.14, 0.14])[None, :]
    # Below the eye it is water and quay near by: clear air, or the water would mirror a pale band.
    mist = np.exp(-np.abs(elevation) / 1.6) * 0.14 * (elevation >= -0.2)
    haze = np.clip(amount + mist * 0.7, 0.0, 0.7)[..., None]
    cool = np.array([0.40, 0.48, 0.58], np.float32)
    warm = np.array([0.74, 0.68, 0.58], np.float32)
    air = cool + (warm - cool) * to_sun[..., None]
    colour = colour * (1 - haze) + air * haze
    deeper = np.clip(-elevation / 1.0, 0.0, 1.0)[..., None]
    return colour * (1 - deeper * np.array([0.42, 0.34, 0.28], np.float32))


def glints(strip, line, solid):
    """Here and there a window catches the sun."""
    random = np.random.default_rng(7)
    light = strip @ np.array([0.25, 0.62, 0.13], np.float32)
    count = 0
    while count < 260:
        x = int(random.integers(2, 3300))
        y = int(random.integers(EYE - 130, EYE - 6))
        if solid[y, x] < 1.0 or light[y, x] < 0.09:
            continue
        strip[y:y + 2, x:x + 2] = strip[y:y + 2, x:x + 2] * 0.3 + np.array([1.5, 1.0, 0.55]) * 0.7
        count += 1


def main():
    strip = load()
    # Wires: the string of lamps over the first hill and the two from the lamp post.
    paint_wire(strip, 0, 190, 540, 325)
    paint_wire(strip, 6144 + 1325, 130, 8192, 352)
    paint_wire(strip, 6144 + 1325, 112, 8192, 198)
    line = refine(strip, traced())
    patch_statue(strip, line)
    patch_shift(strip, line, 6144 + 1206, 6144 + 1340, 395)
    # The chains and posts of the quay under the water's far side: the water above, mirrored.
    edge = EYE + 50
    for first, last in [(2048, 2048 + 200), (6144 + 780, 6144 + 1560), (0, 505)]:
        for r in range(edge, H):
            strip[r, first:last] = strip[max(2 * edge - r, 0), first:last]

    rows = np.arange(H, dtype=np.float32)[:, None]
    solid = np.clip((rows - line[None, :] + 1.0) / 2.0, 0.0, 1.0)
    thin = masts(strip, line)
    alpha = np.maximum(solid, thin)
    # No sky fringe: the edge takes its colour from just inside.
    inside = strip.copy()
    for x in range(W):
        r = int(line[x])
        if 2 <= r < H - 4:
            inside[r - 2:r + 2, x] = strip[r + 3, x]
    colour = morning(inside)
    glints(colour, line, solid)
    # Masts are dark lines in the haze, not slivers of blue sky.
    stick = (thin > solid)[..., None]
    air = (colour @ np.array([0.25, 0.62, 0.13], np.float32))[..., None]
    colour = np.where(stick, colour * 0.35 + air * np.array([0.5, 0.52, 0.56]) * 0.65, colour)
    colour = np.clip(colour, 0.0, 1.0)
    colour = np.where(colour < 0.0031308, colour * 12.92, 1.055 * colour ** (1 / 2.4) - 0.055)
    for q in range(4):
        save("far%d.png" % q, colour[:, q * 2048:(q + 1) * 2048], alpha[:, q * 2048:(q + 1) * 2048])
    # A look at the whole, on a flat sky, for checking by eye.
    sky = np.array([0.72, 0.78, 0.85], np.float32)
    over = colour * alpha[..., None] + sky * (1 - alpha[..., None])
    for q in range(4):
        save("check%d.png" % q, over[:, q * 2048:(q + 1) * 2048], np.ones((H, 2048), np.float32))
    print("rows", H, "eye row", EYE, "top of skyline", line.min())


main()
