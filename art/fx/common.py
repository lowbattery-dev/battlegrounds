# Shared tools for the effect pictures: noise, resizing and PNG writing. Imported by the
# other scripts here; not run by itself. Needs only numpy (the one inside Blender).
import os, sys, zlib, struct
import numpy as np

OUT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "game", "fx", "tex"))
# A different folder may be given: blender ... -P script.py -- <part> <folder>
ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
if len(ARGS) > 1:
    OUT = ARGS[1]

LAT = 64
_lattice = np.random.default_rng(99).random((LAT, LAT, LAT)).astype(np.float32)
_flat = _lattice.ravel()


def noise(x, y, z):
    """Value noise, 0 to 1, repeating every 64 units."""
    x = np.asarray(x, np.float32); y = np.asarray(y, np.float32); z = np.asarray(z, np.float32)
    x, y, z = np.broadcast_arrays(x, y, z)
    ix = np.floor(x).astype(np.int32); iy = np.floor(y).astype(np.int32); iz = np.floor(z).astype(np.int32)
    fx = x - ix; fy = y - iy; fz = z - iz
    fx = fx * fx * (3 - 2 * fx); fy = fy * fy * (3 - 2 * fy); fz = fz * fz * (3 - 2 * fz)
    ix &= 63; iy &= 63; iz &= 63
    jx = (ix + 1) & 63; jy = (iy + 1) & 63; jz = (iz + 1) & 63

    def at(a, b, c):
        return _flat.take((a << 12) | (b << 6) | c)
    a = at(ix, iy, iz); a += (at(jx, iy, iz) - a) * fx
    b = at(ix, jy, iz); b += (at(jx, jy, iz) - b) * fx
    c = at(ix, iy, jz); c += (at(jx, iy, jz) - c) * fx
    d = at(ix, jy, jz); d += (at(jx, jy, jz) - d) * fx
    a += (b - a) * fy
    c += (d - c) * fy
    a += (c - a) * fz
    return a


def fbm(x, y, z, octaves=4, gain=0.5, billow=False):
    total = 0.0; amp = 1.0; norm = 0.0; f = 1.0
    for i in range(octaves):
        n = noise(x * f + i * 17.3, y * f + i * 5.1, z * f + i * 11.7)
        if billow:
            n = np.abs(n * 2 - 1)
        total = total + n * amp; norm += amp; amp *= gain; f *= 2.03
    return total / norm


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def shrink(img, k):
    h, w = img.shape[:2]
    return img.reshape(h // k, k, w // k, k, -1).mean(axis=(1, 3))


def png(name, img):
    """img is rows x columns x 4, 0 to 1."""
    data = (np.clip(img, 0, 1) * 255 + 0.5).astype(np.uint8)
    h, w, c = data.shape
    raw = np.zeros((h, w * c + 1), np.uint8)
    raw[:, 1:] = data.reshape(h, w * c)

    def chunk(tag, body):
        return struct.pack(">I", len(body)) + tag + body + struct.pack(">I", zlib.crc32(tag + body))
    os.makedirs(OUT, exist_ok=True)
    with open(os.path.join(OUT, name), "wb") as f:
        f.write(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 6 if c == 4 else 2, 0, 0, 0))
                + chunk(b"IDAT", zlib.compress(raw.tobytes(), 6)) + chunk(b"IEND", b""))
    print("wrote", name, w, h)
