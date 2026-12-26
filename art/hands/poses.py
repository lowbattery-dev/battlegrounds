# The library of finger poses. Poses that hold something are solved: a test object of the right size
# is placed against the palm and each digit is turned, within human limits, until it rests on the
# object without sinking in. Writes poses.json into the game and reports how deep the skinned glove
# still sinks. Run from the project root, after build_arms.py:
#   tools/blender/.../blender.exe -b --factory-startup -t 3 -P art/hands/poses.py -- <game dir> <work dir> [names]
import sys, os, json
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import common as C

args = sys.argv[sys.argv.index("--") + 1:]
GAME, WORK, ONLY = args[0], args[1], args[2:]
data = np.load(os.path.join(WORK, "hand.npz"))
joints = {n: data["j_" + n] for n in C.FINGERS + ["thumb"]}
axes = C.bone_axes(joints)
skin = np.load(os.path.join(WORK, "skin_right.npz"))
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
    for start in range(3):
        x = np.clip(prefer + rng.normal(0, 18 * start, len(prefer)), lim[:, 0], lim[:, 1])
        c = cost(x)
        step = 16.0
        for it in range(700):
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
            if it % 100 == 99:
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


def library():
    y = PALM

    def relaxed():
        return hand_pose(FINGER_PREF["relaxed"], [3, 8, 2, 8, 12])

    def open_():
        return hand_pose([[-7, -4, 3, 2], [-1, -2, 5, 3], [4, 0, 8, 4], [11, 2, 10, 5]], [-16, -8, 0, -6, -2])

    def reach():
        return hand_pose([[-6, 6, 14, 8], [-1, 12, 22, 12], [4, 18, 30, 17], [10, 22, 34, 20]], [-12, 12, 8, 4, 8])

    def flat():
        return hand_pose([[-8, -3, 6, 6], [-2, 1, 8, 7], [4, 3, 11, 8], [12, 5, 14, 9]], [-22, -4, -4, 4, 8])

    def palm():
        return hand_pose([[1, -5, 2, 0], [0, -3, 3, 1], [-1, -1, 5, 2], [-2, 2, 7, 4]], [14, -6, -6, -4, -6])

    def grip_box(extra_z=0.0):
        M = turn((0, 1, 0), 0) @ AS_GRIP @ turn((1, 0, 0), -13)
        return seat(Obj("box", (-0.01, y - 0.0150, -0.0635 + extra_z), M, half=(0.015, 0.055, 0.0235), round=0.012))

    def pistol(index_at, pull=3e4, stiff=0.3, pref=None):
        o = grip_box()
        rules = {"index": {"target": o.point(index_at), "pull": pull, "stiff": stiff, "couple": 0.3},
                 "thumb": {"target": o.point((-0.02, 0.028, -0.012)), "pull": 6e3, "touch": {1: 0.6, 2: 1.0}, "stiff": 0.3}}
        prefer = [pref or [-3, 20, 30, 16]] + FIST[1:]
        return held(o, rules, prefer, [10, 25, 10, 25, 25])

    def pistol_grip():
        return pistol((0.022, 0.036, -0.066), pref=[-3, 8, 14, 8])

    def trigger():
        return pistol((0.006, 0.030, -0.043), 9e4, 0.15, [-3, 34, 58, 30])

    def trigger_pulled():
        return pistol((0.005, 0.030, -0.036), 9e4, 0.15, [-3, 38, 70, 40])

    def under(r, prefer, z=-0.071, thumb_at=(0.95, 0.35, -0.036)):
        o = Obj("rod", (-0.006, y - r + 0.001, z), AS_GUARD, r=r, half=0.11, axis="z")
        tx, ty, tz = thumb_at
        rules = {"thumb": {"target": o.point((tx * (r + 0.009), ty * r, tz)), "pull": 5e3, "touch": {1: 0.5, 2: 1.0}, "stiff": 0.3}}
        return held(o, rules, prefer, [-6, 8, 0, 6, 8], ("index", "middle", "ring", "pinky", "thumb"))

    def guard():
        return under(0.025, [[-3, 45, 55, 32], [0, 50, 60, 36], [1, 54, 62, 38], [3, 56, 60, 36]])

    def guard_slim():
        return under(0.0175, [[-2, 58, 70, 42], [0, 62, 74, 45], [1, 65, 76, 46], [3, 66, 74, 44]])

    def pump():
        return under(0.022, [[-2, 56, 76, 50], [0, 60, 78, 52], [1, 62, 80, 52], [3, 62, 76, 48]], thumb_at=(0.55, 0.9, -0.028))

    def tube():
        return under(0.04, [[-6, 28, 36, 20], [-1, 32, 40, 22], [4, 36, 42, 24], [10, 38, 42, 24]], thumb_at=(1.0, 0.45, -0.02))

    def upright(r, at_z=-0.068, thumb_at=(-1.0, 1.9, -0.2), M=AS_GRIP, axis="y", kind_at=None):
        o = Obj("rod", kind_at or (-0.008, y - r + 0.001, at_z), M, r=r, half=0.07, axis=axis)
        tx, ty, tz = thumb_at
        rules = {"index": {"touch": WRAP, "stiff": 0.5},
                 "thumb": {"target": o.point((tx * (r + 0.008), ty * r, tz * r)), "pull": 4e3, "touch": {2: 1.0}, "stiff": 0.25}}
        return held(o, rules, FIST, [18, 30, 15, 30, 35], ("index", "middle", "ring", "pinky", "thumb"))

    def foregrip():
        return upright(0.015, thumb_at=(-0.6, 1.6, 0.6))

    def support():
        o = seat(Obj("rod", (-0.008, y - 0.029, -0.07), AS_GRIP @ turn((1, 0, 0), -10), r=0.030, half=0.05, axis="y"))
        rules = {"thumb": {"target": o.point((-0.034, 0.038, -0.028)), "pull": 8e3, "stiff": 0.3}}
        return held(o, rules, [[-2, 52, 60, 36], [0, 56, 62, 38], [1, 60, 64, 38], [3, 60, 62, 36]], [-4, 8, 0, 4, 6],
                    ("index", "middle", "ring", "pinky", "thumb"))

    def stock_wrist():
        M = AS_GRIP @ turn((1, 0, 0), -38)
        o = seat(Obj("rod", (-0.006, y - 0.020, -0.066), M, r=0.021, half=0.09, axis="y"))
        rules = {"index": {"target": o.point((0.008, 0.036, -0.047)), "pull": 8e3, "touch": {0: 0.5}, "stiff": 0.4},
                 "thumb": {"touch": {1: 0.6, 2: 1.0}, "stiff": 0.3}}
        return held(o, rules, [[-3, 40, 50, 28]] + FIST[1:], [12, 30, 15, 25, 30])

    def magazine(hx, hz, z):
        o = seat(Obj("box", (-0.012, y - hx + 0.001, z), AS_GRIP, half=(hx, 0.065, hz), round=0.004))
        rules = {"thumb": {"target": o.point((-hx * 0.3, 0.028, hz + 0.011)), "pull": 7e3, "touch": {2: 1.0}, "stiff": 0.25}}
        return held(o, rules, [[-3, 40, 68, 40], [0, 45, 72, 42], [1, 50, 74, 44], [4, 52, 70, 40]], [-8, 10, 0, 10, 10],
                    ("index", "middle", "ring", "pinky", "thumb"))

    def pincers(o, a_off, b_off, rest):
        """Held between the pads of the thumb and first finger; the others out of the way."""
        rules = {"index": {"target": o.point(a_off), "pull": 9e4, "stiff": 0.12},
                 "thumb": {"target": o.point(b_off), "pull": 9e4, "stiff": 0.12},
                 "middle": {"free": True, "stiff": 3.0}, "ring": {"free": True, "stiff": 3.0},
                 "pinky": {"free": True, "stiff": 3.0}}
        return held(o, rules, [[-3, 40, 45, 25]] + rest, [6, 30, 15, 20, 25],
                    ("index", "thumb", "middle", "ring", "pinky"))

    Q = np.array((-0.036, y - 0.032, -0.108))
    easy = [[0, 46, 58, 34], [2, 58, 68, 40], [5, 64, 72, 42]]

    def pinch():
        o = Obj("rod", Q, basis((1, 0, 0), (0, 1, 0), (0, 0, 1)), r=0.0062, half=0.028, axis="x")
        return pincers(o, (0.0, -0.001, -0.012), (-0.002, 0.004, 0.013), easy)

    def knob():
        o = Obj("sphere", Q + (0.004, 0, 0.004), AS_GRIP, r=0.012)
        return pincers(o, (0.0, 0.004, -0.017), (-0.004, -0.004, 0.018), easy)

    def push():
        o = Obj("sphere", (-0.05, y - 0.012, -0.098), AS_GRIP, r=0.001)
        rules = {n: {"free": True, "stiff": 4.0} for n in C.FINGERS}
        rules["thumb"] = {"target": o.at, "pull": 4e4, "stiff": 0.2}
        return held(o, rules, [[-2, 50, 66, 40], [0, 62, 78, 48], [1, 68, 82, 50], [3, 68, 80, 48]], [-10, 25, 0, -8, -10])

    def hook():
        o = Obj("rod", (-0.022, y - 0.020, -0.114), AS_GUARD, r=0.005, half=0.032, axis="z")
        rules = {"index": {"touch": {1: 1.0, 2: 0.5}, "stiff": 1.5, "couple": 0.2},
                 "middle": {"touch": {1: 1.0, 2: 0.5}, "stiff": 1.5, "couple": 0.2},
                 "ring": {"free": True, "stiff": 3.0}, "pinky": {"free": True, "stiff": 3.0},
                 "thumb": {"free": True, "stiff": 3.0}}
        return held(o, rules, [[-2, 24, 76, 48], [0, 30, 80, 50], [2, 62, 80, 46], [4, 66, 78, 44]], [8, 16, 4, 20, 25])

    def slide():
        o = Obj("box", (-0.01, y - 0.014, -0.082), AS_SLIDE, half=(0.015, 0.0145, 0.08), round=0.003)
        rules = {"thumb": {"target": o.point((-0.024, -0.004, -0.028)), "pull": 8e3, "touch": {2: 1.0}, "stiff": 0.25}}
        return held(o, rules, [[-3, 42, 52, 30], [0, 45, 56, 32], [2, 50, 58, 34], [5, 54, 58, 32]], [0, 30, 0, 10, 12],
                    ("index", "middle", "ring", "pinky", "thumb"))

    def grenade():
        o = Obj("sphere", (-0.012, y - 0.030, -0.072), AS_GRIP, r=0.032)
        return held(o, {"thumb": {"touch": {1: 0.5, 2: 1.0}, "stiff": 0.4}},
                    [[-5, 45, 55, 30], [0, 52, 60, 34], [4, 55, 62, 36], [9, 56, 60, 34]], [0, 25, 10, 20, 25],
                    ("index", "middle", "ring", "pinky", "thumb"))

    def pin():
        a, o, x = held(Obj("sphere", (0, 0, 0), AS_GRIP, r=0.0), {
            "index": {"free": True, "stiff": 9}, "middle": {"free": True, "stiff": 9},
            "ring": {"free": True, "stiff": 9}, "pinky": {"free": True, "stiff": 9},
            "thumb": {"free": True, "stiff": 9}},
            [[-4, 30, 82, 52], [0, 42, 56, 30], [3, 52, 64, 36], [7, 56, 64, 36]], [6, 18, 6, 18, 22])
        pts, rad, seg, pad = capsules("index", a)
        mid = 0.5 * (pts[seg == 1][0] + pad)
        return a, Obj("sphere", mid, AS_GRIP, r=0.0), x

    def knife():
        return upright(0.0145, thumb_at=(0.9, -0.6, -2.0), M=AS_BLADE, axis="z")

    return {"relaxed": relaxed, "open": open_, "reach": reach, "pistol_grip": pistol_grip, "trigger": trigger,
            "trigger_pulled": trigger_pulled, "guard": guard, "guard_slim": guard_slim, "foregrip": foregrip,
            "pump": pump, "support": support, "magazine": lambda: magazine(0.0125, 0.030, -0.066),
            "magazine_small": lambda: magazine(0.010, 0.018, -0.079), "pinch": pinch, "push": push, "hook": hook,
            "knob": knob, "slide": slide, "palm": palm, "tube": tube, "grenade": grenade, "pin": pin,
            "knife": knife, "stock_wrist": stock_wrist, "flat": flat}


OUT = os.path.join(GAME, "weapons/viewmodel/hands/poses.json")
table = json.load(open(OUT))["poses"] if ONLY and os.path.exists(OUT) else {}
for name, make in library().items():
    if ONLY and name not in ONLY:
        continue
    angles, obj, _ = make()
    V = posed(angles)
    sink = 0.0
    shape = None
    if obj.size.get("r", 1.0) > 0.002:
        sink = max(0.0, -float(obj.sdf(V).min()))
        shape = {"kind": obj.kind, **{k: (list(v) if isinstance(v, tuple) else v) for k, v in obj.size.items()}}
    np.save(os.path.join(WORK, "pose_%s.npy" % name), V)
    print("POSE %-15s deepest %.1f mm  %s" % (name, sink * 1000, " ".join(
        "%s:%s" % (b[:2] + b[-1], "/".join("%d" % round(float(v)) for v in angles[b])) for b in sorted(angles))), flush=True)
    table[name] = {"angles": {b: [round(float(v), 2) for v in angles[b]] for b in angles},
                   "grip": [round(float(v), 5) for v in list(obj.M.T.reshape(9)) + list(obj.at)],
                   "shape": shape, "sink_mm": round(sink * 1000, 1)}

Mx = np.array([-1.0, 1, 1])
sides = {}
for side in ("right", "left"):
    J = {k: v * (Mx if side == "left" else 1) for k, v in joints.items()}
    sides[side] = {b: [[round(float(c), 5) for c in a] for a in axs] for b, axs in C.bone_axes(J).items()}
if sides["left"]:
    # Turning axes of the mirrored hand: the mirror of a turn keeps its angle and flips y and z.
    sides["left"] = {b: [[a[0], -a[1], -a[2]] for a in axs] for b, axs in sides["right"].items()}
json.dump({"axes": sides, "poses": table}, open(OUT, "w"), separators=(",", ":"))
