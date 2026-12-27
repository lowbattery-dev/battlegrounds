# Puts both hands on every gun: seats the palms on the real metal and wood, wraps each finger round it and lays the
# first finger on the trigger. Reads build/guns/<id>/model.glb and gun.json (made by art/guns/<id>.py) and writes
# hands.json next to them; the game's import tool stores the result with the gun.
#   blender -b --factory-startup -t 3 -P art/hands/fit.py -- <build/guns folder> ak47 m16 ... [--left]
# Then: godot --headless --path game --script res://weapons/models/refit_hands.gd -- ak47 m16 ...
import sys, os, json, math
import bpy
import numpy as np
from mathutils.bvhtree import BVHTree
from mathutils.kdtree import KDTree

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import common as C
import solver as S

args = sys.argv[sys.argv.index("--") + 1:]
# --left: only the left hand on the fore-end, the rest stays as it was.
LEFT_ONLY = "--left" in args
args = [a for a in args if a != "--left"]
FOLDER, IDS = args[0], args[1:]
MIRROR = np.array([-1.0, 1.0, 1.0])
UP = np.array([0.0, 1.0, 0.0])
# How far the first finger lies above the middle of a hand on a pistol grip.
TRIGGER_UP = 0.035
# Which way each forearm runs from its wrist at the hip, in the gun's space: towards the elbows of
# weapons/viewmodel/arms.gd. The hand is turned to run on in this line, so the wrist stays straight.
FOREARM = C.unit((0.2, -0.3, 0.93))
FOREARM_PISTOL = C.unit((0.14, -0.45, 0.88))
FOREARM_LEFT = C.unit((-0.5, -0.42, 0.75))
FOREARM_LEFT_PISTOL = C.unit((-0.3, -0.5, 0.81))
# Degrees the wrist may be bent in a fit, and how deep the glove may be left in the metal.
BEND = 14.0
SINKS = 0.0045
S.EFFORT[:] = [2, 320]


class Field:
    """How far every point near the hand is from the gun, measured once on a grid. Negative is inside."""
    STEP = 0.003

    def __init__(self, parts, middle, reach=(0.10, 0.12, 0.14), cloud=None):
        # The part with the most faces first: it sets a short limit for the search in all the others.
        trees = [BVHTree.FromPolygons(v, f) for v, f in sorted(parts, key=lambda p: -len(p[1]))]
        self.low = np.array(middle, float) - reach
        self.shape = np.ceil(2 * np.array(reach) / self.STEP).astype(int) + 1
        coarse = self._measure(trees, cloud, self.STEP * 3, (self.shape + 5) // 3 + 1)
        # Only the shell round the surface needs the fine grid.
        i, j, k = np.meshgrid(*[np.arange(n) for n in self.shape], indexing="ij")
        rough = self._sample(coarse, np.stack([i, j, k], -1).reshape(-1, 3) / 3.0)
        near = np.abs(rough) < 0.011
        spots = self.low + np.stack([i, j, k], -1).reshape(-1, 3)[near] * self.STEP
        rough[near] = self._distances(trees, cloud, spots)
        self.values = rough.reshape(self.shape)

    def _measure(self, trees, cloud, step, shape):
        i, j, k = np.meshgrid(*[np.arange(n) for n in shape], indexing="ij")
        return self._distances(trees, cloud, self.low + np.stack([i, j, k], -1).reshape(-1, 3) * step).reshape(shape)

    @staticmethod
    def _distances(trees, cloud, spots):
        out = np.full(len(spots), 0.2)
        for n, q in enumerate(spots.tolist()):
            best = 0.2
            for tree in trees:
                at, normal, _, far = tree.find_nearest(q, abs(best))
                if at is None or far >= abs(best):
                    continue
                side = (q[0] - at[0]) * normal[0] + (q[1] - at[1]) * normal[1] + (q[2] - at[2]) * normal[2]
                best = min(best, far if side >= 0 or far > 0.02 else -far)
            if cloud is not None:
                best = min(best, cloud.find(q)[2] - 0.0035)
            out[n] = best
        return out

    @staticmethod
    def _sample(grid, at):
        top = np.array(grid.shape) - 1.001
        at = np.clip(at, 0, top)
        whole = at.astype(int)
        f = at - whole
        i, j, k = whole.T
        u, v, w = f.T
        c = grid
        return ((c[i, j, k] * (1 - u) + c[i + 1, j, k] * u) * (1 - v) + (c[i, j + 1, k] * (1 - u) + c[i + 1, j + 1, k] * u) * v) * (1 - w) \
            + ((c[i, j, k + 1] * (1 - u) + c[i + 1, j, k + 1] * u) * (1 - v) + (c[i, j + 1, k + 1] * (1 - u) + c[i + 1, j + 1, k + 1] * u) * v) * w

    def __call__(self, points):
        return self._sample(self.values, (points - self.low) / self.STEP)


class Held:
    """A gun as the hand meets it. R and t place the wrist's frame in the gun's space (the game's axes)."""
    kind = "gun"

    def __init__(self, field, R, t):
        self.field, self.R, self.t = field, np.array(R, float), np.array(t, float)

    def world(self, p):
        return np.asarray(p) @ self.R.T + self.t

    def local(self, q):
        return (np.asarray(q, float) - self.t) @ self.R

    def sdf(self, p):
        return self.field(self.world(p))


def load(folder):
    """The gun's parts as points and faces, in the game's axes, and the same mirrored for the left hand."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=os.path.join(folder, "model.glb"))
    plain, mirrored = {}, {}
    for obj in bpy.context.scene.objects:
        if obj.type != "MESH" or obj.name.split(".")[0] in ("round", "projectile"):
            continue
        name = obj.name.split(".")[0]
        verts = [obj.matrix_world @ v.co for v in obj.data.vertices]
        verts = [(v.x, v.z, -v.y) for v in verts]
        faces = [tuple(p.vertices) for p in obj.data.polygons]
        plain[name] = (verts, faces)
        mirrored[name] = ([(-x, y, z) for x, y, z in verts], [f[::-1] for f in faces])
    return plain, mirrored


_hand = S.W[:, S.NAMES.index("hand")] > 0.55
_low = S.VERTS[:, 1] < 0.0
# The heel and ball of the palm, and the web between thumb and first finger.
PALM = S.VERTS[_hand & _low & (S.VERTS[:, 2] < -0.02)][::3]
WEB = S.VERTS[(np.abs(S.VERTS[:, 0] + 0.034) < 0.010) & (np.abs(S.VERTS[:, 2] + 0.062) < 0.014)][::2]


def turned(M, degrees, axis):
    return C.rot(axis, degrees) @ M


def in_line(R, forearm, round_axis=None):
    """Turns a hand until it runs on in the line of its forearm, within BEND. round_axis is the axis of what
    is held: turning round that first leaves the grip as it was."""
    if round_axis is not None:
        axis = C.unit(round_axis)
        flat = lambda v: C.unit(v - axis * (v @ axis))
        now, want = flat(R[:, 2]), flat(forearm)
        swing = math.degrees(math.atan2(np.cross(now, want) @ axis, now @ want))
        R = turned(R, swing, axis)
    apart = math.degrees(math.acos(max(-1.0, min(1.0, float(R[:, 2] @ forearm)))))
    if apart > BEND:
        R = turned(R, apart - BEND, C.unit(np.cross(R[:, 2], forearm)))
    return R


def settle(held, angles, wrap_again):
    """Where the glove is still in the metal the whole hand backs off along the way out, and closes again."""
    for _ in range(4):
        points = held.world(S.posed(angles))
        depth = held.field(points)
        if -depth.min() <= SINKS:
            break
        deep = points[depth < -SINKS]
        out = np.zeros(3)
        for i in range(3):
            step = np.eye(3)[i] * 0.003
            out[i] = (held.field(deep + step) - held.field(deep - step)).sum()
        if np.linalg.norm(out) < 1e-6:
            break
        held.t = held.t + C.unit(out) * min(-depth.min() - SINKS + 0.001, 0.004)
        angles = wrap_again()
    return angles


def seat(held, along_palm=0.014, back=0.0):
    """Press the palm on: out of the metal, but touching. back also slides it until the web meets the back of a grip."""
    normal = held.R @ UP
    ahead = held.R @ np.array([0.0, 0.0, -1.0])
    start = held.t.copy()
    best, best_cost = start, 1e9
    slides = np.linspace(-back, back, 13) if back else [0.0]
    for push in np.linspace(-along_palm, along_palm, 15):
        for slide in slides:
            held.t = start - normal * push + ahead * slide
            palm = held.sdf(PALM)
            cost = (np.minimum(palm + 0.0020, 0) ** 2).sum() * 3e4 + max(palm.min() + 0.0010, 0) ** 2 * 9e5
            if back:
                web = held.sdf(WEB)
                cost += (np.minimum(web + 0.0015, 0) ** 2).sum() * 3e4 + max(web.min(), 0) ** 2 * 6e5
            cost += (push ** 2 + slide ** 2) * 40
            if cost < best_cost:
                best, best_cost = held.t.copy(), cost
    held.t = best
    return held


def wrap(held, rules, prefer, thumb, order=("middle", "ring", "pinky", "index", "thumb")):
    angles, _, _ = S.held(held, rules, prefer, thumb, order)
    return angles


def skin_of(held, angles):
    """The posed glove as points in the gun's space, for the other hand to rest on."""
    points = held.world(S.posed(angles))
    tree = KDTree(len(points))
    for i, p in enumerate(points):
        tree.insert(p, i)
    tree.balance()
    return points, tree


def report(name, held, angles):
    gap = held.sdf(S.posed(angles)[::2])
    tips = []
    for digit in C.FINGERS + ["thumb"]:
        points, radius, _, _ = S.capsules(digit, angles)
        tips.append("%s %.0f" % (digit, (held.sdf(points) - radius).min() * 1000))
    print("  %-15s sinks %.1f mm; nearest, mm: %s; back of hand %s" % (name, max(0.0, -gap.min()) * 1000, ", ".join(tips),
                                                        np.round(held.R[:, 2], 2)))


def saved(held, angles, left=False):
    R, t = held.R.copy(), held.t.copy()
    if left:
        R, t = np.diag(MIRROR) @ R @ np.diag(MIRROR), t * MIRROR
    return {"wrist": [round(float(v), 5) for v in list(R.reshape(9)) + list(t)],
            "angles": {b: [round(float(v), 2) for v in angles[b]] for b in angles}}


def right_hand(trees, gun):
    pistol = gun.get("hold") == "PISTOL"
    grip, lean = np.array(gun["points"]["grip"], float), gun.get("grip_lean", 16.0)
    on_stock = lean > 42 or gun.get("stock_wrist", False)
    if on_stock:
        middle = grip
        at, raked = np.array((-0.006, S.PALM - 0.020, -0.066)), 38
        prefer = [[-3, 40, 50, 28]] + S.FIST[1:]
    else:
        # The hand sits as high as the trigger wants it, on the grip's own axis.
        height = -0.008 - TRIGGER_UP
        middle = np.array([grip[0], height, grip[2] - (height - grip[1]) * math.tan(math.radians(lean))])
        at, raked = np.array((-0.010, S.PALM - 0.015, -0.0635)), 13
        prefer = [[-3, 34, 58, 30]] + S.FIST[1:]
    field = Field(trees, middle + (0, 0.01, -0.01))
    if not on_stock:
        # Lower it until the second finger can pass under the trigger guard.
        slope = math.tan(math.radians(lean))
        for _ in range(12):
            ahead = middle + np.array([0.0, 0.001, -0.036])
            if field(ahead + np.array([[x, 0.0, 0.0] for x in (-0.012, 0.0, 0.012)])).min() > 0.0095:
                break
            middle = middle + np.array([0.0, -0.002, 0.002 * slope])
    # On a pistol the thumb starts out curled round the grip. Left to itself it can end up standing beside the sights.
    thumb = [18, 45, -25, 55, 35] if gun.get("hold") == "PISTOL" else [10, 25, 10, 25, 25]
    R = turned(S.AS_GRIP.T, -(lean - raked) * 0.8, (1, 0, 0))
    if not on_stock:
        # Over the wrist of an old stock the hand already lies along it; turning it further puts it in the wood.
        slope = math.radians(lean)
        R = in_line(R, FOREARM_PISTOL if pistol else FOREARM, (0.0, math.cos(slope), -math.sin(slope)))
    held = seat(Held(field, R, middle - R @ at), 0.014, 0.018)
    # On a long gun the thumb lies down the near side of the grip or stock, low, not up over the receiver.
    over = middle + np.array([-0.022, 0.004, -0.022])
    out = {}
    pad = held.local((0.002, -0.0085, -0.0125))
    rules = {"index": {"target": pad, "pull": 9e4, "stiff": 0.12, "couple": 0.3},
             "thumb": {"touch": {1: 0.7, 2: 1.0}, "stiff": 0.6}}
    if not pistol:
        rules["thumb"] = {"target": held.local(over), "pull": 6e3, "touch": {2: 1.0}, "stiff": 0.3}
    for finger in ("middle", "ring", "pinky"):
        rules[finger] = {"touch": {0: 0.6, 1: 1.0, 2: 1.0}, "stiff": 0.9}
    angles = settle(held, wrap(held, rules, prefer, thumb), lambda: wrap(held, rules, prefer, thumb))
    # A pull is the same hand with the first finger curled a little further.
    pulled = {b: np.array(v, float) for b, v in angles.items()}
    for bone, more in (("index2", 5.0), ("index3", 7.0)):
        pulled[bone][0] += more
    for name, posed_as in (("trigger", angles), ("trigger_pulled", pulled)):
        out[name] = (held, posed_as)
        report(name, held, posed_as)
    return out


def right_on_knife(trees, gun):
    """A closed fist round a handle that points along the blade, with the forearm coming from behind, below and right."""
    grip = np.array(gun["points"]["grip"], float)
    ahead = C.unit(np.array(gun["points"]["muzzle"], float) - grip)
    elbow = FOREARM.copy()
    elbow = C.unit(elbow - ahead * (elbow @ ahead))
    lying = np.array([np.cross(elbow, -ahead), elbow, -ahead]).T
    r = gun.get("guard_half", 0.0145)
    at = np.array((-0.008, S.PALM - r, -0.068))
    R = lying @ S.AS_BLADE.T
    held = seat(Held(Field(trees, grip), R, grip - R @ at), 0.02)
    rules = {"thumb": {"touch": {1: 0.4, 2: 1.0}, "stiff": 0.4}}
    angles = wrap(held, rules, S.FIST, [18, 30, 15, 30, 35], ("index", "middle", "ring", "pinky", "thumb"))
    report("trigger", held, angles)
    return {"trigger": (held, angles)}


def left_under(trees, gun, kind):
    """Cradling a fore-end, pump or tube from below and left. The hand runs on in the line of the forearm, which comes
    from behind and below: turned forward along the barrel and rising with it. Across the barrel the wrist would break."""
    point, half = np.array(gun["points"]["guard"], float) * MIRROR, gun.get("guard_half", 0.026)
    r = 0.040 if kind == "TUBE" else 0.025
    at = np.array((-0.006, S.PALM - r + 0.001, -0.071))
    R = turned(S.AS_GUARD.T, -48, (0, 1, 0))
    R = turned(R, 25, C.unit(np.cross(R @ np.array([0.0, 0.0, -1.0]), UP)))
    R = in_line(R, FOREARM_LEFT * MIRROR)
    held = seat(Held(Field(trees, point + (0, 0.02, 0)), R, point + UP * r - R @ at), 0.03)
    # The thumb lies along the side of the fore-end, pointing forward.
    side = held.local(point + np.array([half + 0.006, 0.008, -0.075]))
    rules = {"thumb": {"target": side, "pull": 5e3, "touch": {1: 0.5, 2: 1.0}, "stiff": 0.3}}
    prefer = [[-3, 45, 55, 32], [0, 50, 60, 36], [1, 54, 62, 38], [3, 56, 60, 36]]
    close = lambda: wrap(held, rules, prefer, [-6, 8, 0, 6, 8], ("index", "middle", "ring", "pinky", "thumb"))
    return held, settle(held, close(), close)


def left_upright(trees, gun, point, lean=0.0, half=0.015, cloud=None, thumb_to=None, forearm=FOREARM_LEFT):
    """Round something upright: a front grip, a magazine, or the right hand on a pistol. thumb_to: where the thumb lies."""
    at = np.array((-0.010, S.PALM - half, -0.068))
    R = turned(S.AS_GRIP.T, -lean, (1, 0, 0))
    slope = math.radians(lean)
    R = in_line(R, forearm * MIRROR, (0.0, math.cos(slope), -math.sin(slope)))
    middle = np.array(point, float) * MIRROR
    held = seat(Held(Field(trees, middle, cloud=cloud), R, middle - R @ at), 0.022)
    prefer = [[-3, 45, 66, 40], [0, 50, 70, 42], [1, 54, 72, 44], [4, 56, 70, 40]]
    rules = {"thumb": {"touch": {1: 0.4, 2: 1.0}, "stiff": 0.5}}
    if thumb_to is not None:
        rules["thumb"] = {"target": held.local(np.array(thumb_to, float) * MIRROR), "pull": 2e4, "touch": {2: 1.0}, "stiff": 0.3}
    close = lambda: wrap(held, rules, prefer, [-4, 14, 4, 14, 14], ("index", "middle", "ring", "pinky", "thumb"))
    return held, settle(held, close(), close)


def fit(name):
    folder = os.path.join(FOLDER, name)
    gun = json.load(open(os.path.join(folder, "gun.json")))
    points = gun["points"]
    if "grip" not in points:
        return
    print("HANDS", name)
    plain, mirrored = load(folder)
    if LEFT_ONLY:
        if gun.get("hold", "GUARD") in ("GUARD", "PUMP", "TUBE") and "guard" in points:
            file = os.path.join(folder, "hands.json")
            out = json.load(open(file))
            left = left_under([t for n, t in mirrored.items() if n != "trigger"], gun, gun.get("hold", "GUARD"))
            report("hold", *left)
            out["hold"] = saved(*left, left=True)
            json.dump(out, open(file, "w"), separators=(",", ":"))
        return
    steady = [t for n, t in plain.items() if n not in ("trigger",)]
    right = right_on_knife(steady, gun) if gun.get("feed") == "BLADE" else right_hand(steady, gun)
    out = {n: saved(h, a) for n, (h, a) in right.items()}
    hold = gun.get("hold", "GUARD")
    still = [t for n, t in mirrored.items() if n != "trigger"]
    left = None
    if hold in ("GUARD", "PUMP", "TUBE") and "guard" in points:
        left = left_under(still, gun, hold)
    elif hold == "FOREGRIP" and "guard" in points:
        left = left_upright(still, gun, points["guard"], 0.0, gun.get("guard_half", 0.016))
    elif hold == "MAGAZINE" and "guard" in points:
        # Held by the magazine the thumb lies on its near side; left to itself it stands up over the gun.
        along = np.array(points["guard"], float) + np.array([-0.022, 0.014, -0.012])
        left = left_upright(still, gun, points["guard"], 0.0, 0.0125, thumb_to=along)
    elif hold == "PISTOL":
        held, angles = right["trigger"]
        cloud_points, _ = skin_of(held, angles)
        tree = KDTree(len(cloud_points))
        for i, p in enumerate(cloud_points * MIRROR):
            tree.insert(p, i)
        tree.balance()
        lean = gun.get("grip_lean", 14.0)
        middle = np.array(points["grip"], float) + np.array([0.0, -0.004, -0.010])
        # The thumb lies forward along the frame, under the slide, where it hides neither slide nor sights.
        along = (-0.0225, min(points["muzzle"][1] - 0.026, 0.006), -0.032)
        left = left_upright(still, gun, middle, lean - 10, 0.030, tree, along, FOREARM_LEFT_PISTOL)
    if left:
        report("hold", *left)
        out["hold"] = saved(*left, left=True)
    if "magazine" in mirrored and "load_point" in points and gun.get("feed", "BOX") in ("BOX", "BELT"):
        only = [mirrored["magazine"]]
        mag = left_upright(only, gun, points["load_point"], 0.0, 0.0125)
        report("magazine", *mag)
        out["magazine"] = saved(*mag, left=True)
    json.dump(out, open(os.path.join(folder, "hands.json"), "w"), separators=(",", ":"))


for one in IDS:
    fit(one)
