# How a hand closes on something: the glove's joints and skin, test objects, and the search that turns each
# digit, within human limits, until it rests on the object without sinking in. Used by poses.py (the library
# of poses) and fit.py (both hands on every real gun). Runs inside Blender.
# Everything is a right hand in the game's wrist frame: fingers -z, back of the hand +y, thumb -x, metres.
import os
import numpy as np
import common as C

DATA = os.path.join(os.path.dirname(os.path.abspath(__file__)), "data")
# Tries, and steps in each try, when solving one digit.
EFFORT = [3, 700]
data = np.load(os.path.join(DATA, "hand.npz"))
joints = {n: data["j_" + n] for n in C.FINGERS + ["thumb"]}
axes = C.bone_axes(joints)
skin = np.load(os.path.join(DATA, "skin_right.npz"))
VERTS, W, NAMES = skin["verts"], skin["W"], [str(n) for n in skin["names"]]

# Where the leather of the palm is, below the middle of the hand.
_near = (np.abs(VERTS[:, 0] + 0.008) < 0.016) & (np.abs(VERTS[:, 2] + 0.07) < 0.012)
PALM = float(np.percentile(VERTS[_near, 1], 6))


def basis(x, y, z):
    return np.array([x, y, z], float).T


def turn(axis, degrees):
    return C.rot(axis, degrees)


# Object frames, as they sit in a right hand: the columns are the gun's x, y, z.
AS_GRIP = basis((0, 1, 0), (-1, 0, 0), (0, 0, 1))      # upright in the fist, thumb end up
AS_GUARD = basis((0, 0, 1), (0, -1, 0), (1, 0, 0))     # lying across the palm, hand below it
AS_SLIDE = basis((0, 0, -1), (0, 1, 0), (1, 0, 0))     # lying across the palm, hand above it
AS_BLADE = basis((0, 1, 0), (0, 0, 1), (1, 0, 0))      # through the fist, blade past the thumb


class Obj:
    """A test object: its frame in the wrist's frame, and its shape in that frame."""

    def __init__(self, kind, at, M, **size):
        self.kind, self.at, self.M, self.size = kind, np.array(at, float), M, size

    def sdf(self, p):
        q = (p - self.at) @ self.M
        s = self.size
        if self.kind == "sphere":
            return np.linalg.norm(q, axis=1) - s["r"]
        if self.kind == "rod":
            i = "xyz".index(s["axis"])
            side = [k for k in range(3) if k != i]
            d = np.stack([np.linalg.norm(q[:, side], axis=1) - s["r"], np.abs(q[:, i]) - s["half"]], 1)
        else:
            rnd = s.get("round", 0.004)
            d = np.abs(q) - (np.array(s["half"]) - rnd)
            return np.linalg.norm(np.maximum(d, 0), axis=1) + np.minimum(d.max(1), 0) - rnd
        return np.linalg.norm(np.maximum(d, 0), axis=1) + np.minimum(d.max(1), 0)

    def point(self, p):
        """A point given in the object's frame."""
        return self.at + self.M @ np.array(p, float)


def capsules(name, angles):
    """Sample points along a posed digit, their radius, and which segment each is on."""
    T = C.transforms(joints, axes, angles, name)
    pts, rad, seg = [], [], []
    for i in range(3):
        R, rest, at = T["%s%d" % (name, i + 1)]
        a = at
        e = at + R @ (joints[name][i + 1] - joints[name][i])
        if i == 2:
            # Stop short of the very tip: the capsule's round end makes up the rest.
            e = a + (e - a) * 0.82
        for s in ([0.45, 0.72, 1.0] if i == 0 else [0.2, 0.5, 0.75, 1.0]):
            if name == "thumb" and i == 0 and s < 0.8:
                continue
            pts.append(a + (e - a) * s)
            rad.append(C.RADIUS[name][i])
            seg.append(i)
    tip_R, _, tip_at = T[name + "3"]
    pad = tip_at + tip_R @ (joints[name][3] - joints[name][2]) * 0.72
    return np.array(pts), np.array(rad), np.array(seg), pad


LIMITS = {
    "finger": np.array([[-16, 16], [-30, 92], [-8, 108], [-6, 78]], float),
    "thumb": np.array([[-55, 55], [-35, 65], [-55, 55], [-25, 75], [-25, 85]], float),
}


def unpack(name, x):
    if name == "thumb":
        return {"thumb1": x[0:3], "thumb2": x[3:4], "thumb3": x[4:5]}
    return {name + "1": x[0:2], name + "2": x[2:3], name + "3": x[3:4]}


def solve(name, obj, prefer, rule, others):
    """Random search for the angles of one digit. rule: touch (segments that should rest on the
    object), target (where the pad should be), stiff (how strongly to keep to the preference)."""
    lim = LIMITS["thumb" if name == "thumb" else "finger"]
    prefer = np.array(prefer, float)
    stiff = rule.get("stiff", 1.0)

    def cost(x):
        pts, rad, seg, pad = capsules(name, unpack(name, x))
        c = 0.0
        if obj is not None:
            gap = obj.sdf(pts) - rad
            sink = np.minimum(gap + 0.0012, 0)
            c += (sink ** 2).sum() * 4e5
            for s, w in rule.get("touch", {}).items():
                c += w * max(gap[seg == s].min(), 0) ** 2 * 6e4
        for op, orad in others:
            d = np.linalg.norm(pts[:, None] - op[None], axis=2) - (rad[:, None] + orad[None]) * 0.86
            c += (np.minimum(d, 0) ** 2).sum() * 1.2e4
        if "target" in rule:
            c += ((pad - rule["target"]) ** 2).sum() * rule.get("pull", 4e4)
        c += stiff * (((x - prefer) / 45.0) ** 2).sum() * 0.05
        if name != "thumb":
            c += ((x[3] - x[2] * 0.66) / 40.0) ** 2 * 0.12 * rule.get("couple", 1.0)
            c += ((x[0] - prefer[0]) / 12.0) ** 2 * 0.06
        else:
            c += (max(x[4] - 55.0, 0) / 12.0) ** 2 * 0.1
        return c

    rng = np.random.default_rng(abs(hash(name)) % 1000 + 3)
    rng = np.random.default_rng(len(name) * 7 + int(name[0] == "r") + 11)
    best, best_c = None, 1e18
    for start in range(EFFORT[0]):
        x = np.clip(prefer + rng.normal(0, 18 * start, len(prefer)), lim[:, 0], lim[:, 1])
        c = cost(x)
        step = 16.0
        for it in range(EFFORT[1]):
            y = x.copy()
            k = rng.integers(len(x))
            if rng.random() < 0.6:
                y[k] += rng.normal(0, step)
            else:
                y += rng.normal(0, step * 0.45, len(x))
            y = np.clip(y, lim[:, 0], lim[:, 1])
            d = cost(y)
            if d < c:
                x, c = y, d
            if it % (EFFORT[1] // 7) == EFFORT[1] // 7 - 1:
                step *= 0.7
        if c < best_c:
            best, best_c = x, c
    return best


def posed(angles):
    """The whole glove, skinned."""
    R = {n: (np.eye(3), np.zeros(3), np.zeros(3)) for n in NAMES}
    for name in C.FINGERS + ["thumb"]:
        R.update(C.transforms(joints, axes, angles, name))
    out = np.zeros_like(VERTS)
    for i, n in enumerate(NAMES):
        M, rest, at = R[n]
        sel = W[:, i] > 0
        out[sel] += W[sel, i:i + 1] * ((VERTS[sel] - rest) @ M.T + at)
    return out


FINGER_PREF = {"relaxed": [[-2, 8, 18, 10], [0, 12, 24, 14], [1, 17, 30, 18], [4, 22, 34, 20]]}
FIST = [[0, 72, 85, 52], [0, 76, 90, 55], [0, 78, 90, 55], [2, 74, 88, 54]]
WRAP = {0: 0.3, 1: 1.0, 2: 1.0}
THUMB_REST = [4, 6, 0, 10, 12]


def hand_pose(fingers, thumb, grip_at=(-0.008, PALM - 0.001, -0.07), M=None):
    """A pose written by hand."""
    a = {}
    for n, x in zip(C.FINGERS, fingers):
        a.update(unpack(n, np.array(x, float)))
    a.update(unpack("thumb", np.array(thumb, float)))
    return a, Obj("sphere", grip_at, AS_GRIP if M is None else M, r=0.0), None


_palm_verts = VERTS[W[:, NAMES.index("hand")] > 0.55]


def seat(obj):
    """Ease an object away from the palm until the heel of the hand no longer sinks into it."""
    for _ in range(40):
        if obj.sdf(_palm_verts).min() > -0.0025:
            break
        obj.at = obj.at + (0, -0.0004, 0)
    return obj


def held(obj, rules, prefer=FIST, thumb_pref=THUMB_REST, order=("middle", "ring", "pinky", "index", "thumb")):
    """A pose solved round an object."""
    done, others, a = {}, [], {}
    for name in order:
        i = C.FINGERS.index(name) if name != "thumb" else None
        p = thumb_pref if name == "thumb" else prefer[i]
        rule = rules.get(name, {"touch": WRAP, "stiff": 0.5})
        x = solve(name, obj if not rule.get("free") else None, p, rule, others)
        a.update(unpack(name, x))
        pts, rad, seg, pad = capsules(name, unpack(name, x))
        others.append((pts, rad))
        done[name] = x
    return a, obj, done
