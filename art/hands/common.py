# Shared facts about the hand: where its joints are and how they turn. Used by build_arms.py and
# poses.py (both run inside Blender; see those files).
# All coordinates are the game's wrist frame: fingers -z, back of the right hand +y, its thumb -x, metres.
import numpy as np

FINGERS = ["index", "middle", "ring", "pinky"]
# Knuckle and fingertip of each finger, and the four points of the thumb, read off the source
# mesh from above as (x, z) in the game's frame. Height y is measured from the mesh.
FLAT = {
    "index": [(-0.038, -0.097), (-0.054, -0.188)],
    "middle": [(-0.011, -0.095), (-0.0187, -0.203)],
    "ring": [(0.012, -0.092), (0.012, -0.193)],
    "pinky": [(0.032, -0.087), (0.052, -0.164)],
    "thumb": [(-0.029, -0.018), (-0.050, -0.064), (-0.072, -0.091), (-0.091, -0.111)],
}
SHARES = [0.0, 0.47, 0.75, 1.0]
# Thickness of the glove round each bone, for fitting fingers to objects.
RADIUS = {"index": [0.0118, 0.0107, 0.0095], "middle": [0.0119, 0.0108, 0.0095],
          "ring": [0.0113, 0.0103, 0.0092], "pinky": [0.0103, 0.0092, 0.0085],
          "thumb": [0.0175, 0.0128, 0.0108]}
PALM_DOWN = np.array([0.0, -1.0, 0.0])


def unit(v):
    v = np.asarray(v, float)
    return v / (np.linalg.norm(v) + 1e-12)


def joints_from(verts):
    """Four joint points (knuckle, two joints, tip) for each digit, centred in the flesh."""
    def height(x, z):
        near = (np.abs(verts[:, 0] - x) < 0.009) & (np.abs(verts[:, 2] - z) < 0.006)
        if not near.any():
            near = np.argsort((verts[:, 0] - x) ** 2 + (verts[:, 2] - z) ** 2)[:6]
        ys = verts[near, 1]
        return 0.5 * (ys.min() + ys.max())
    out = {}
    for name, pts in FLAT.items():
        if name != "thumb":
            a, b = np.array(pts[0]), np.array(pts[1])
            pts = [tuple(a + (b - a) * s) for s in SHARES]
        out[name] = np.array([[x, height(x, z), z] for x, z in pts])
        if name != "thumb":
            # The very tip is measured where the flesh is thin; keep it in line.
            out[name][3, 1] = out[name][2, 1] + (out[name][2, 1] - out[name][1, 1]) * 0.6
    return out


def bone_axes(joints):
    """For every posed bone the axes it turns about, in the order the angles are stored."""
    axes = {}
    for name in FINGERS:
        for i in range(3):
            d = unit(joints[name][i + 1] - joints[name][i])
            flex = unit(np.cross(d, PALM_DOWN))
            axes["%s%d" % (name, i + 1)] = [flex] if i else [np.array([0.0, 1.0, 0.0]), flex]
    d = unit(joints["thumb"][1] - joints["thumb"][0])
    # Thumb base: swing in the plane of the palm, lower towards the palm side, and roll.
    axes["thumb1"] = [np.array([0.0, 1.0, 0.0]), unit(np.cross(d, PALM_DOWN)), d]
    for i in (1, 2):
        d = unit(joints["thumb"][i + 1] - joints["thumb"][i])
        axes["thumb%d" % (i + 1)] = [unit(np.cross(d, unit([0.75, -0.65, 0.0])))]
    axes["palm_ring"] = [np.array([0.0, 0.0, 1.0])]
    axes["palm_pinky"] = [np.array([0.0, 0.0, 1.0])]
    return axes


def palm_heads(joints):
    return {"ring": np.array([0.008, 0.0, -0.028]), "pinky": np.array([0.02, 0.0, -0.028])}


def rot(axis, degrees):
    x, y, z = unit(axis)
    a = np.radians(degrees)
    c, s, t = np.cos(a), np.sin(a), 1 - np.cos(a)
    return np.array([[t*x*x+c, t*x*y-s*z, t*x*z+s*y],
                     [t*x*y+s*z, t*y*y+c, t*y*z-s*x],
                     [t*x*z-s*y, t*y*z+s*x, t*z*z+c]])


def chain_of(name):
    """Bones from the hand out to the tip of one digit."""
    bones = ["%s%d" % (name, i) for i in (1, 2, 3)]
    return (["palm_" + name] if name in ("ring", "pinky") else []) + bones


def transforms(joints, axes, angles, name):
    """Posed (rotation, rest joint, moved joint) of each bone of one digit."""
    heads = {"%s%d" % (name, i + 1): joints[name][i] for i in range(3)}
    if name in ("ring", "pinky"):
        heads["palm_" + name] = palm_heads(joints)[name]
    R, at_rest, at = np.eye(3), None, None
    out = {}
    for bone in chain_of(name):
        head = heads[bone]
        moved = head.copy() if at_rest is None else at + R @ (head - at_rest)
        for axis, angle in zip(axes[bone], angles.get(bone, [0.0] * len(axes[bone]))):
            R = R @ rot(axis, angle)
        at_rest, at = head, moved
        out[bone] = (R.copy(), at_rest, at)
    return out
