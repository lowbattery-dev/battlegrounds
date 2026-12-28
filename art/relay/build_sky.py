"""The relay ridge's sky: the photograph taken on Stierberg (Poly Haven stierberg_sunrise, CC0) with its
firs and snow field taken out, so that only sky is left for the game's own mountains to stand against.

blender -b --factory-startup -t 2 -P art/relay/build_sky.py
"""
import bpy, os
import numpy as np

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
SRC = "C:/projects/BattleGrounds/downloads/polyhaven/skies/stierberg_sunrise_flat.jpg"
OUT = os.path.join(ROOT, "game", "art", "relay", "sky.jpg")
W, H = 2048, 1024

image = bpy.data.images.load(SRC)
image.scale(W, H)
pix = np.empty(W * H * 4, np.float32)
image.pixels.foreach_get(pix)
sky = pix.reshape(H, W, 4)[::-1, :, :3].copy()  # top row first

# Where trees stand (share of the width) and how high they reach, in degrees.
trees = np.zeros(W)
for a, b, high in ((0.0, 0.04, 14.0), (0.055, 0.53, 14.0), (0.53, 0.56, 8.0), (0.645, 0.70, 14.0), (0.70, 0.97, 27.0), (0.97, 1.0, 14.0)):
    trees[int(a * W):int(b * W)] = high
x = np.arange(W)
lum = sky @ np.array([0.3, 0.59, 0.11])
for row in range(H):
    up = 90.0 - (row + 0.5) / H * 180.0
    if up > 30.0:
        continue
    if up < 5.5:
        sky[row] = sky[row - 1]
        continue
    free = trees < up
    # A twig against the sky is darker than the sky beside it.
    free &= lum[row] > np.median(lum[row][free]) * 0.86
    for c in range(3):
        sky[row, :, c] = np.interp(x, x[free], sky[row, free, c], period=W)
# Smooth along the horizon, more the lower one looks: no stripes left from the filling.
for row in range(H):
    up = 90.0 - (row + 0.5) / H * 180.0
    if up > 30.0:
        continue
    half = int(4 + 46 * min(1.0, (30.0 - up) / 22.0))
    line = np.concatenate([sky[row, -half:], sky[row], sky[row, :half]])
    kernel = np.ones(half * 2 + 1) / (half * 2 + 1)
    for c in range(3):
        sky[row, :, c] = np.convolve(line[:, c], kernel, "valid")

# And up and down, so no step shows where the filling began.
top = int((90.0 - 34.0) / 180.0 * H)
low = int((90.0 - 3.0) / 180.0 * H)
for _ in range(2):
    band = sky[top - 24:low + 24]
    total = np.cumsum(np.concatenate([np.zeros((1,) + band.shape[1:], np.float64), band]), axis=0)
    sky[top:low] = ((total[49:] - total[:-49]) / 49.0)[:low - top]

out = bpy.data.images.new("sky", W, H, alpha=True)
rgba = np.ones((H, W, 4), np.float32)
rgba[:, :, :3] = sky[::-1]
out.pixels.foreach_set(rgba.ravel())
out.filepath_raw = OUT
out.file_format = "JPEG"
out.save(quality=93)
print("sky written")
