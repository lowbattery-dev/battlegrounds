# Puts both hands on every gun: seats the palms on the real metal and wood, wraps each finger round it and lays the
# first finger on the trigger. Reads build/guns/<id>/model.glb and gun.json (made by art/guns/<id>.py) and writes
# hands.json next to them; the game's import tool stores the result with the gun.
#   blender -b --factory-startup -t 3 -P art/hands/fit.py -- <build/guns folder> ak47 m16 ... [--left | --ease]
# --ease keeps the hands as they are and only takes the glove out of the metal where it still sinks in.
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
EASE_ONLY = "--ease" in args
args = [a for a in args if a not in ("--left", "--ease")]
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


# How deep the leather may be left in the metal at the very end: it is soft, and 2 mm do not show.
SOFT = 0.002
_parts = {}
for _digit in C.FINGERS + ["thumb"]:
    _columns = [i for i, n in enumerate(S.NAMES) if n.startswith(_digit) or n == "palm_" + _digit]
    _parts[_digit] = np.where(S.W[:, _columns].sum(1) > 0.35)[0]
_body = np.where((S.W[:, S.NAMES.index("hand")] > 0.6) & (S.VERTS[:, 2] < 0.01))[0]


def digit_skin(digit, angles):
    """The leather of one digit, posed."""
    sel = _parts[digit]
    T = C.transforms(S.joints, S.axes, angles, digit)
    out = np.zeros((len(sel), 3))
    for i, n in enumerate(S.NAMES):
        w = S.W[sel, i:i + 1]
        if not w.any():
            continue
        M, rest, at = T.get(n, (np.eye(3), 0.0, 0.0))
        out += w * ((S.VERTS[sel] - rest) @ M.T + at)
    return out


def ease_digit(held, angles, digit):
    """Opens or swings one digit no further than it takes for its leather to leave the metal and still touch."""
    names = ["%s%d" % (digit, i) for i in (1, 2, 3)]
    sizes = [len(S.axes[n]) for n in names]
    start = np.concatenate([np.array(angles[n], float) for n in names])
    limit = S.LIMITS["thumb" if digit == "thumb" else "finger"]

    def as_angles(x):
        out, at = {}, 0
        for n, size in zip(names, sizes):
            out[n], at = x[at:at + size], at + size
        return out

    first = held.sdf(digit_skin(digit, as_angles(start)))
    if first.min() >= -SOFT:
        return
    reach = min(max(float(first.min()), 0.0), 0.003)

    def cost(x):
        d = held.sdf(digit_skin(digit, as_angles(x)))
        deep = np.minimum(d + SOFT * 0.7, 0)
        return (deep ** 2).sum() * 2e5 + float(deep.min()) ** 2 * 3e6 + max(float(d.min()) - reach, 0) ** 2 * 2e5 \
            + (((x - start) / 30.0) ** 2).sum() * 0.12

    rng = np.random.default_rng(len(digit) * 13 + 5)
    best, best_cost, step = start, cost(start), 12.0
    for it in range(420):
        y = best.copy()
        if rng.random() < 0.6:
            y[rng.integers(len(y))] += rng.normal(0, step)
        else:
            y += rng.normal(0, step * 0.45, len(y))
        y = np.clip(y, limit[:, 0], limit[:, 1])
        c = cost(y)
        if c < best_cost:
            best, best_cost = y, c
        if it % 70 == 69:
            step *= 0.72
    angles.update(as_angles(best))


def ease_hand(held, angles):
    """Shifts and tips the whole closed hand until it is out of the metal, without letting the palm float."""
    skin = S.posed(angles)[::2]
    palm = S.VERTS[_body]
    centre = np.array((0.0, -0.01, -0.075))
    start_R, start_t = held.R.copy(), held.t.copy()
    if held.sdf(skin).min() >= -SOFT:
        return

    def place(x):
        R = start_R
        for i in range(3):
            R = turned(R, x[3 + i], np.eye(3)[i])
        held.R = R
        # It turns about the middle of the hand.
        held.t = start_t + x[:3] + start_R @ centre - R @ centre

    def cost(x):
        place(x)
        deep = np.minimum(held.sdf(skin) + SOFT * 0.7, 0)
        return (deep ** 2).sum() * 3e4 + float(deep.min()) ** 2 * 3e6 + max(float(held.sdf(palm).min()) - 0.0015, 0) ** 2 * 2e6 \
            + (x[:3] ** 2).sum() * 4e3 + ((x[3:] / 25.0) ** 2).sum() * 0.15

    rng = np.random.default_rng(29)
    scale = np.array([0.004] * 3 + [5.0] * 3)
    best, best_cost, step = np.zeros(6), cost(np.zeros(6)), 1.0
    for it in range(500):
        y = best + rng.normal(0, step, 6) * scale * (rng.random(6) < 0.5)
        if np.linalg.norm(y[:3]) > 0.018 or np.abs(y[3:]).max() > 16.0:
            continue
        c = cost(y)
        if c < best_cost:
            best, best_cost = y, c
        if it % 80 == 79:
            step *= 0.7
    place(best)


def ease(held, angles):
    """The last step of every fit: nothing of the glove is left more than a soft 2 mm in the metal."""
    angles = {b: np.array(v, float) for b, v in angles.items()}
    for _ in range(2):
        ease_hand(held, angles)
        for digit in C.FINGERS + ["thumb"]:
            ease_digit(held, angles, digit)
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
    angles = ease(held, angles)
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
    angles = settle(held, close(), close)
    return held, ease(held, angles)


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
    angles = settle(held, close(), close)
    return held, ease(held, angles)


def loaded(entry, field, left):
    """A saved hand back on its gun (the left one in the mirrored gun)."""
    w = np.array(entry["wrist"], float)
    R, t = w[:9].reshape(3, 3), w[9:]
    if left:
        R, t = np.diag(MIRROR) @ R @ np.diag(MIRROR), t * MIRROR
    return Held(field, R, t), {b: np.array(v, float) for b, v in entry["angles"].items()}


def ease_saved(name):
    """Takes the hands a gun already has out of its metal, leaving everything else as it was."""
    folder = os.path.join(FOLDER, name)
    file = os.path.join(folder, "hands.json")
    if not os.path.exists(file):
        return
    gun = json.load(open(os.path.join(folder, "gun.json")))
    out = json.load(open(file))
    print("HANDS", name)
    plain, mirrored = load(folder)
    for hold, left in (("trigger", False), ("hold", True), ("magazine", True)):
        if hold not in out:
            continue
        parts = mirrored if left else plain
        trees = [t for n, t in parts.items() if n == "magazine"] if hold == "magazine" else [t for n, t in parts.items() if n != "trigger"]
        wrist = loaded(out[hold], None, left)[0].t
        cloud = None
        if hold == "hold" and gun.get("hold") == "PISTOL" and "trigger" in out:
            # The second hand of a pistol rests on the first.
            right, right_angles = loaded(out["trigger"], None, False)
            points = right.world(S.posed(right_angles)) * MIRROR
            cloud = KDTree(len(points))
            for i, p in enumerate(points):
                cloud.insert(p, i)
            cloud.balance()
        held, angles = loaded(out[hold], None, left)
        # The middle of the hand: ahead of the wrist.
        held.field = Field(trees, held.world((0.0, -0.01, -0.085)), (0.12, 0.13, 0.14), cloud)
        before = max(0.0, -held.sdf(S.posed(angles)).min()) * 1000
        angles = ease(held, angles)
        d = held.sdf(S.posed(angles))
        worst = int(d.argmin())
        print("  %-10s sinks %.1f -> %.1f mm (%s at %s; %d points over 3 mm)" % (hold, before, max(0.0, -d.min()) * 1000,
              S.NAMES[int(S.W[worst].argmax())], np.round(S.VERTS[worst], 3), int((d < -0.003).sum())))
        out[hold] = saved(held, angles, left)
        if hold == "trigger" and "trigger_pulled" in out:
            # The same hand with the first finger curled as much further as before.
            pulled = {b: np.array(v, float) for b, v in angles.items()}
            for bone, more in (("index2", 5.0), ("index3", 7.0)):
                pulled[bone][0] += more
            out["trigger_pulled"] = saved(held, pulled, False)
    json.dump(out, open(file, "w"), separators=(",", ":"))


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
    (ease_saved if EASE_ONLY else fit)(one)
