"""Makes the picture that guns, gloves and metal props mirror: the map's sky, a row of buildings and the ground.

Each smaller copy of the picture (mip level) is blurred the way a rougher surface would blur it, so the game gets
true-looking reflections from one cheap texture read. Level 0 is for polished steel, level 5 for flat paint.
The photograph gets the same calming as in game/art/world/sky.gdshader, or steel would mirror a sky bluer than the
one the player sees.

blender -b --factory-startup -t 4 -P art/guns/surroundings.py -- <sky.hdr> <name> <ground r,g,b> <turn degrees>
"""
import bpy, math, os, sys
import numpy as np

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
sky_path, name, ground, turn = sys.argv[sys.argv.index("--") + 1:][:4]
ground = np.array([float(v) for v in ground.split(",")], np.float32)
ROUGH = [0.04, 0.2, 0.4, 0.6, 0.8]
# Taken from the blue on top of what the visible sky loses: gunmetal should look grey, not navy.
BLUE_TAKEN = 0.32
# The average brightness of a finished picture.
MEAN = 0.32
SIZES = [(512, 256), (256, 128), (128, 64), (64, 32), (32, 16), (16, 8)]


def load(path):
    image = bpy.data.images.load(path)
    w, h = image.size
    pixels = np.empty(w * h * 4, np.float32)
    image.pixels.foreach_get(pixels)
    return pixels.reshape(h, w, 4)[::-1, :, :3]


def shrink(picture, w, h):
    H, W = picture.shape[:2]
    while W >= w * 2 and H >= h * 2:
        picture = (picture[0::2, 0::2] + picture[1::2, 0::2] + picture[0::2, 1::2] + picture[1::2, 1::2]) / 4
        H, W = picture.shape[:2]
    return picture


def directions(w, h):
    """The way each pixel looks: x right, y up, -z ahead, the same as the game's sky."""
    u = (np.arange(w) + 0.5) / w * math.tau
    v = (np.arange(h) + 0.5) / h * math.pi
    u, v = np.meshgrid(u, v)
    d = np.stack([np.sin(v) * np.sin(u), np.cos(v), -np.sin(v) * np.cos(u)], -1)
    return d.astype(np.float32), (np.sin(v) * (math.tau / w) * (math.pi / h)).astype(np.float32)


def calmed(sky, look):
    """The sky the way the game shows it: less blue, its glare rolled off, warm haze along the horizon."""
    haze, glow = np.array([0.571, 0.604, 0.604], np.float32), np.array([1.0, 0.71, 0.393], np.float32)
    brightest = (sky.sum(-1) >= np.quantile(sky.sum(-1), 0.9998))[..., None]
    sun = (look * brightest).sum((0, 1))
    sun = np.array([sun[0], np.hypot(sun[0], sun[2]) * 0.6, sun[2]], np.float32)
    near = np.clip(look @ (sun / np.linalg.norm(sun)), 0, 1)[..., None]
    light = (sky @ np.array([0.25, 0.6, 0.15], np.float32))[..., None]
    sky = (sky + (light - sky) * (0.28 + BLUE_TAKEN)) / (1 + np.maximum(light - 0.6, 0) * 0.75)
    band = haze + (glow - haze) * near ** 3
    sky = sky + (band - sky) * np.exp(-np.maximum(look[..., 1:2], 0) * 9) * 0.78
    return sky + glow * near ** 12 * 0.25


sky = load(sky_path)
sky = np.roll(sky, int(round(float(turn) / 360 * sky.shape[1])), axis=1)
sky = shrink(sky, 512, 256)
look, solid = directions(512, 256)
sky = calmed(sky, look)
# The sun is a lamp of its own in the game, so here it is only a bright patch.
bright = sky.max(-1, keepdims=True)
sky = sky * np.minimum(1.0, 9.0 / np.maximum(bright, 1e-6))
up = look[..., 1]
above = up > 0
light_on_ground = (sky * (up * solid * above)[..., None]).sum((0, 1)) / math.pi
floor = ground * light_on_ground * 1.7
# A skyline: flat-roofed buildings of different heights and shades all round.
rng = np.random.default_rng(7)
azimuth = np.arange(512) / 512
edges = np.sort(rng.random(17))
which = np.searchsorted(edges, azimuth) % 17
height = np.radians(rng.uniform(2.0, 17.0, 17))[which]
shade = rng.uniform(0.25, 1.15, 17)[which]
elevation = np.arcsin(np.clip(up, -1, 1))
walls = (elevation < height[None, :]) & (elevation > -0.05)
scene = np.where(above[..., None], sky, floor[None, None] * (0.55 + 0.45 * np.clip(-elevation / 0.9, 0, 1))[..., None])
scene = np.where(walls[..., None], floor[None, None] * shade[None, :, None], scene).astype(np.float32)
# Every map starts from the same brightness, so MapAtmosphere.hands_light means the same everywhere.
scene *= MEAN / float((scene.mean(-1) * solid).sum() / solid.sum())

levels = [scene]
# The first blur is so slight that the eight neighbours are enough.
small = shrink(scene, 256, 128)
near = (small + np.roll(small, 1, 1) + np.roll(small, -1, 1)) / 3
levels.append((near + np.roll(near, 1, 0) + np.roll(near, -1, 0)) / 3)
levels[1][[0, -1]] = near[[0, -1]]
source = shrink(scene, 128, 64)
source_look, source_solid = directions(128, 64)
flat_look = source_look.reshape(-1, 3)
flat = source.reshape(-1, 3) * source_solid.reshape(-1, 1)
weight = source_solid.reshape(-1)
for level in range(2, 6):
    w, h = SIZES[level]
    out_look, _ = directions(w, h)
    out_look = out_look.reshape(-1, 3)
    result = np.empty((w * h, 3), np.float32)
    for start in range(0, w * h, 512):
        cosine = np.clip(out_look[start:start + 512] @ flat_look.T, 0, 1)
        if level == 5:
            lobe = cosine
        else:
            a2 = ROUGH[level] ** 4
            half = np.sqrt((1 + cosine) / 2)
            lobe = a2 / np.square(half * half * (a2 - 1) + 1) * cosine
        result[start:start + 512] = (lobe @ flat) / np.maximum(lobe @ weight, 1e-9)[:, None]
    levels.append(result.reshape(h, w, 3))
while levels[-1].shape[1] > 1:
    last = levels[-1]
    h, w = max(last.shape[0] // 2, 1), max(last.shape[1] // 2, 1)
    levels.append(last[: h * 2, : w * 2].reshape(h, -1, w, 2, 3).mean((1, 3)) if last.shape[0] > 1 else last.reshape(1, w, 2, 3).mean(2))

out = os.path.join(ROOT, "build", "surroundings")
os.makedirs(out, exist_ok=True)
with open(os.path.join(out, name + ".bin"), "wb") as f:
    for level in levels:
        # Packed as three 9-bit colours that share one exponent, the format the graphics chip reads.
        rgb = np.clip(level, 0, 65408).astype(np.float64)
        top = rgb.max(-1)
        exponent = np.maximum(-16, np.floor(np.log2(np.maximum(top, 1e-9)))) + 16
        step = 2.0 ** (exponent - 24)
        spill = np.floor(top / step + 0.5) >= 512
        exponent, step = exponent + spill, np.where(spill, step * 2, step)
        parts = np.floor(rgb / step[..., None] + 0.5).astype(np.uint32)
        f.write((parts[..., 0] | parts[..., 1] << 9 | parts[..., 2] << 18 | exponent.astype(np.uint32) << 27).astype(np.uint32).tobytes())
print("levels", [l.shape[:2] for l in levels], "ground light", light_on_ground, "mean", [round(float(l.mean()), 3) for l in levels[:6]])
