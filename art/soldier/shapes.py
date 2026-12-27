"""Shapes and facts shared by the soldier scripts: where the joints are, and the small builders
(lofts, boxes, tubes) everything the soldier wears is made from.

Blender space: x the soldier's right, y forward, z up, in metres. The game's space is (x, z, -y)."""
import math
import numpy as np


def v(*p):
    return np.array(p, float)


def unit(a):
    a = np.asarray(a, float)
    return a / (np.linalg.norm(a) + 1e-12)


def smooth(a, lo, hi):
    """0 at lo, 1 at hi, eased; lo may be above hi."""
    t = np.clip((np.asarray(a, float) - lo) / (hi - lo), 0, 1)
    return t * t * (3 - 2 * t)


def both(name, point):
    """A joint and its mirror image: the soldier's left is -x."""
    return {name + "_r": v(*point), name + "_l": v(-point[0], point[1], point[2])}


# Measured from the base body.
JOINTS = {"root": v(0, 0, 0), "pelvis": v(0, -0.01, 0.97), "spine_01": v(0, -0.005, 1.07),
          "spine_02": v(0, -0.008, 1.19), "spine_03": v(0, -0.02, 1.32), "neck_01": v(0, -0.018, 1.50),
          "Head": v(0, 0.005, 1.61)}
for _name, _at in (("clavicle", (0.028, -0.005, 1.45)), ("upperarm", (0.185, -0.028, 1.43)),
                   ("lowerarm", (0.300, -0.025, 1.185)), ("hand", (0.402, 0.028, 0.935)),
                   ("thigh", (0.095, -0.005, 0.935)), ("calf", (0.108, -0.012, 0.505)),
                   ("foot", (0.120, -0.030, 0.095)), ("ball", (0.130, 0.095, 0.030))):
    JOINTS.update(both(_name, _at))
# The top of the upper arm, which takes only half the arm's roll.
for _side in ("r", "l"):
    JOINTS["shoulder_" + _side] = JOINTS["upperarm_" + _side].copy()


def hand_frame(side):
    """Rest of the hand bone, as the columns x, y, z of the glove's frame: fingers -z, back +y."""
    s = 1.0 if side == "r" else -1.0
    along = unit(JOINTS["hand_" + side] - JOINTS["lowerarm_" + side])
    out = v(s, 0, 0)
    out = unit(out - along * np.dot(out, along))
    z = -along
    return np.array([np.cross(out, z), out, z]).T


# Fingers: the bone, its parent and where it starts in the glove's own frame (right hand).
FINGERS = [("thumb_01", (-0.029, -0.004, -0.028)), ("index_01", (-0.038, 0.0, -0.095)),
           ("middle_01", (0.004, 0.0, -0.093))]
for _side in ("r", "l"):
    _f = hand_frame(_side)
    for _name, _at in FINGERS:
        _p = v(*_at)
        if _side == "l":
            _p[0] = -_p[0]
        JOINTS["%s_%s" % (_name, _side)] = JOINTS["hand_" + _side] + _f @ _p

PARENTS = {"root": "", "pelvis": "root", "spine_01": "pelvis", "spine_02": "spine_01", "spine_03": "spine_02",
           "neck_01": "spine_03", "Head": "neck_01"}
for _s in ("l", "r"):
    PARENTS.update({"clavicle_" + _s: "spine_03", "upperarm_" + _s: "clavicle_" + _s,
                    "shoulder_" + _s: "clavicle_" + _s,
                    "lowerarm_" + _s: "upperarm_" + _s, "hand_" + _s: "lowerarm_" + _s,
                    "thigh_" + _s: "pelvis", "calf_" + _s: "thigh_" + _s, "foot_" + _s: "calf_" + _s,
                    "ball_" + _s: "foot_" + _s})
    for _name, _ in FINGERS:
        PARENTS["%s_%s" % (_name, _s)] = "hand_" + _s
# Parents come before children.
BONES = ["root", "pelvis", "spine_01", "spine_02", "spine_03", "neck_01", "Head"]
for _s in ("l", "r"):
    BONES += ["%s_%s" % (n, _s) for n in ("clavicle", "shoulder", "upperarm", "lowerarm", "hand", "thumb_01", "index_01",
                                          "middle_01", "thigh", "calf", "foot", "ball")]


# ------------------------------------------------------------------ builders: each gives (verts, faces)

def loft(rings, closed=True, cap_start=False, cap_end=False):
    """Skin rows of equally many points."""
    n = len(rings[0])
    verts = [np.asarray(p, float) for r in rings for p in r]
    faces = []
    for r in range(len(rings) - 1):
        for i in range(n if closed else n - 1):
            a, b = r * n + i, r * n + (i + 1) % n
            faces.append([a, b, b + n, a + n])
    if cap_start:
        faces.append(list(range(n))[::-1])
    if cap_end:
        faces.append([(len(rings) - 1) * n + i for i in range(n)])
    return np.array(verts), faces


def superring(centre, ax, ay, rx, ry, n=16, power=2.0, start=0.0):
    """A ring that is round at power 2 and boxy above it, in the plane of ax and ay."""
    out = []
    for i in range(n):
        a = start + math.tau * i / n
        c, s = math.cos(a), math.sin(a)
        out.append(centre + ax * rx * math.copysign(abs(c) ** (2 / power), c)
                   + ay * ry * math.copysign(abs(s) ** (2 / power), s))
    return out


def box(centre, size, axes=None, bevel=0.012, taper=1.0, bulge=0.0):
    """A soft-cornered block. axes are its right, forward and up; taper narrows the top."""
    ax, ay, az = axes if axes is not None else (v(1, 0, 0), v(0, 1, 0), v(0, 0, 1))
    w, d, h = size[0] / 2, size[1] / 2, size[2] / 2
    b = min(bevel, w * 0.8, d * 0.8, h * 0.8)
    rings = []
    for z, shrink in ((-h, b), (-h + b, 0.0), (h - b, 0.0), (h, b)):
        t = 1.0 + (taper - 1.0) * (z + h) / (2 * h)
        rx, ry = (w - shrink) * t, (d - shrink)
        c = centre + az * z
        # On a shallow block the end rows are too thin for the full corner, and would fold over themselves.
        k = min(b, rx * 0.9, ry * 0.9)
        pts = [(rx, ry - k), (rx - k, ry), (0.0, ry + bulge), (-rx + k, ry), (-rx, ry - k),
               (-rx, -ry + k), (-rx + k, -ry), (rx - k, -ry), (rx, -ry + k)]
        rings.append([c + ax * px + ay * py for px, py in pts])
    return loft(rings, cap_start=True, cap_end=True)


def tube(path, radius, n=6, flat=1.0, cap=True):
    """A rod or strap along points. radius may be one number or one per point."""
    path = [np.asarray(p, float) for p in path]
    radii = radius if isinstance(radius, (list, tuple)) else [radius] * len(path)
    rings, side = [], None
    for i, p in enumerate(path):
        t = unit(path[min(i + 1, len(path) - 1)] - path[max(i - 1, 0)])
        if side is None:
            side = unit(np.cross(t, v(0, 0, 1) if abs(t[2]) < 0.9 else v(0, 1, 0)))
        side = unit(side - t * np.dot(side, t))
        up = np.cross(t, side)
        rings.append(superring(p, side, up, radii[i], radii[i] * flat, n))
    return loft(rings, cap_start=cap, cap_end=cap)


def strap(path, width, thick, normals):
    """A flat band lying on the body: normals point away from it at each path point."""
    rings = []
    for i, p in enumerate(path):
        t = unit(path[min(i + 1, len(path) - 1)] - path[max(i - 1, 0)])
        n = unit(normals[i] - t * np.dot(normals[i], t))
        s = np.cross(t, n)
        w, h = width / 2, thick / 2
        rings.append([p + s * w - n * h, p + s * w + n * h, p - s * w + n * h, p - s * w - n * h])
    return loft(rings, cap_start=True, cap_end=True)
