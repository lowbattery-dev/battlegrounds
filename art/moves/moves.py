"""Turns recorded movements of Microsoft's Rocketbox library (MIT, downloads/rocketbox/moves) into our own
small movement files: how every bone has turned from standing, 15 times a second, in the game's space
(x the person's right, y up, forward -z). Nothing of the source's proportions is kept but what the game
scales to each body.

  blender -b --factory-startup -t 2 -P art/moves/moves.py -- <work dir> [name ...]     (a few names a run)
  godot --headless --path game -s res://characters/moves/pack.gd -- <work dir>

The first command writes <work dir>/<name>.json and .bin; the second makes characters/moves/library.res.
A movement is read at 30 a second and every second frame kept. Loops are closed by easing their tail
into their head, a walk's travel is taken out (its speed is kept) and feet that stand still are pinned.
"""
import bpy, glob, json, math, os, sys
import numpy as np
from mathutils import Matrix

LIBRARY = os.environ.get("LIBRARY", "C:/projects/BattleGrounds/downloads/rocketbox")
# Any person of the library gives the pose the bones are bound in.
BIND_PERSON = "Police_Male_02"
RATE = 15
# Longer recordings are cut here: nobody waits long enough to see the rest, and each stays small.
MOST = 16.0

# name: (file, loops, options). Options: trim=(from, to) seconds, walk=True, plant=False.
CLIPS = {
    # waiting, breathing, looking about
    "breathe": ("m_idle_breathe_01", True, {}),
    "weight": ("m_idle_neutral_01", True, {}),
    "weight_2": ("m_idle_neutral_02", True, {}),
    "shift": ("m_idle_neutral_04", True, {}),
    "shift_2": ("m_idle_neutral_05", True, {}),
    "look_round": ("m_idle_look_around_01", True, {}),
    "look_round_2": ("m_idle_look_around_02", True, {}),
    "roll_neck": ("m_idle_roll_head_01", True, {}),
    "loosen": ("m_idle_shake_arms_01", True, {}),
    "wait": ("m_idle_waiting_01", True, {}),
    "wait_2": ("m_idle_waiting_02", True, {}),
    "uneasy": ("m_idle_nervous_01", True, {}),
    "look_out": ("m_idle_look_around_03", True, {}),
    # talking and listening
    "talk_calm": ("m_gestic_talk_neutral_01", False, {}),
    "talk_calm_2": ("m_gestic_talk_neutral_02", False, {}),
    "talk_easy": ("m_gestic_talk_relaxed_01", False, {}),
    "talk_urgent": ("m_gestic_talk_angry_01", False, {}),
    "talk_keen": ("m_gestic_talk_excited_01", False, {}),
    "talk_nervous": ("m_gestic_talk_nervous_01", False, {}),
    "talk_sure": ("m_gestic_talk_self_assured_01", False, {}),
    "listen": ("m_gestic_listen_neutral_01", True, {}),
    "listen_2": ("m_gestic_listen_neutral_02", True, {}),
    "nod": ("m_gestic_listen_accept_01", False, {}),
    "shake_head": ("m_gestic_listen_deny_01", False, {}),
    "think": ("m_gestic_thoughtful_01", False, {}),
    "shrug": ("m_gestic_shrug_01", False, {}),
    "show_left": ("m_gestic_talk_left_01", False, {}),
    "show_right": ("m_gestic_talk_right_01", False, {}),
    "show_left_2": ("m_gestic_presentation_left_01", False, {}),
    "show_right_2": ("m_gestic_presentation_right_01", False, {}),
    "wave_on": ("m_wave_01", False, {}),
    "wave": ("m_wave_02", False, {}),
    "knock": ("m_knock_door", False, {}),
    # low and seated
    "sit": ("m_sit_chair_breathe_01", True, {}),
    "sit_wait": ("m_sit_chair_idle_neutral_01", True, {}),
    "sit_down": ("m_sit_down_chair_01", False, {}),
    "stand_up": ("m_sit_stand_up_chair_01", False, {}),
    "crouch": ("m_crouch_idle", True, {}),
    "crouch_talk": ("m_crouch_gestic", True, {}),
    "work_table": ("m_work_table", True, {}),
    "read": ("m_documents_idle", True, {}),
    # on the move
    "hurt_walk": ("m_walk_bruised", True, {"walk": True}),
}

# Library (Blender) space to the game's: x the person's right, y up, forward -z.
C = np.array([[-1.0, 0, 0], [0, 0, 1], [0, 1, 0]])
SIDES = ["R", "L"]
FINGERS = ["Finger0", "Finger01", "Finger02", "Finger1", "Finger11", "Finger12", "Finger2", "Finger21",
           "Finger22", "Finger3", "Finger31", "Finger32", "Finger4", "Finger41", "Finger42"]


def unit(a):
    return a / (np.linalg.norm(a) + 1e-12)


def frame(along, ref):
    """A basis with x along the bone and y towards ref, as columns."""
    x = unit(along)
    y = unit(ref - x * np.dot(ref, x))
    return np.column_stack([x, y, np.cross(x, y)])


def hand_frame(wrist, index, middle, pinky, side):
    """The wrist frame of the game: fingers -z, back of the hand +y (as art/soldier/people.py has it)."""
    along = unit(middle - wrist)
    across = pinky - index
    if side == "L":
        across = -across
    across = unit(across - along * np.dot(across, along))
    z = -along
    return np.column_stack([across, unit(np.cross(z, across)), z])


def quat(m):
    q = Matrix(m.tolist()).to_quaternion()
    return np.array([q.x, q.y, q.z, q.w])


def load(path):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.fbx(filepath=path)
    return [o for o in bpy.data.objects if o.type == "ARMATURE"][0]


def place(matrix):
    """A bone's turn and place in the game's space, from its world matrix."""
    m = np.array(matrix)
    turn = m[:3, :3] / np.linalg.norm(m[:3, :3], axis=0)
    return C @ turn, C @ m[:3, 3]


def read_bind():
    arm = load(glob.glob(os.path.join(LIBRARY, BIND_PERSON, "*.fbx"))[0])
    out = {}
    for bone in arm.data.bones:
        out[bone.name.replace("Bip01 ", "")] = place(arm.matrix_world @ bone.matrix_local)
    return out


def read_frames(path):
    arm = load(path)
    scene = bpy.context.scene
    first, last = 1e9, -1e9
    for action in bpy.data.actions:
        first, last = min(first, action.frame_range[0]), max(last, action.frame_range[1])
    frames = []
    names = [b.name for b in arm.data.bones]
    for f in range(int(first), int(last) + 1):
        scene.frame_set(f)
        world = arm.matrix_world
        frames.append({n.replace("Bip01 ", ""): place(world @ arm.pose.bones[n].matrix) for n in names})
    return frames, scene.render.fps


class Bind:
    def __init__(self, bones):
        self.turn = {n: b[0] for n, b in bones.items()}
        self.at = {n: b[1] for n, b in bones.items()}
        at = self.at
        ref = np.array([0.0, 0.0, -1.0])
        self.upper, self.lower, self.hand = {}, {}, {}
        for s in SIDES:
            self.upper[s] = frame(at[s + " Forearm"] - at[s + " UpperArm"], ref)
            self.lower[s] = frame(at[s + " Hand"] - at[s + " Forearm"], ref)
            self.hand[s] = hand_frame(at[s + " Hand"], at[s + " Finger1"], at[s + " Finger2"], at[s + " Finger4"], s)
        self.ankle = 0.5 * (at["R Foot"][1] + at["L Foot"][1])
        self.pelvis = at["Pelvis"][1]
        self.leg = np.linalg.norm(at["L Calf"] - at["L Thigh"]) + np.linalg.norm(at["L Foot"] - at["L Calf"])


def read_pose(bind, f):
    """One frame: what the game keeps of it."""
    def turned(name):
        return f[name][0] @ bind.turn[name].T

    out = {"hips_at": f["Pelvis"][1].copy(), "hips": quat(turned("Pelvis")), "chest": quat(turned("Spine2")),
           "head": quat(turned("Head"))}
    for s in SIDES:
        side = s.lower()
        hip, knee, ankle = f[s + " Thigh"][1], f[s + " Calf"][1], f[s + " Foot"][1]
        line = unit(ankle - hip)
        bend = knee - hip - line * np.dot(knee - hip, line)
        foot = turned(s + " Foot")
        toe = foot.T @ turned(s + " Toe0")
        out["foot_" + side] = ankle.copy()
        out["knee_" + side] = unit(bend + foot @ np.array([0.0, 0.0, -0.02]))
        out["footturn_" + side] = quat(foot)
        out["toe_" + side] = math.degrees(math.atan2(toe[2, 1], toe[2, 2]))
        out["clav_" + side] = quat(turned(s + " Clavicle"))
        out["upper_" + side] = quat(turned(s + " UpperArm") @ bind.upper[s])
        out["lower_" + side] = quat(turned(s + " Forearm") @ bind.lower[s])
        hand = turned(s + " Hand")
        out["hand_" + side] = quat(hand @ bind.hand[s])
        out["fingers_" + side] = np.concatenate([quat(hand.T @ turned("%s %s" % (s, n))) for n in FINGERS])
    return out


def gather(poses):
    out = {k: np.array([p[k] for p in poses], float) for k in poses[0]}
    for key, a in out.items():
        # A turn and its negative are the same: keep neighbours on the same side, so they blend the short way.
        if a.ndim == 2 and a.shape[1] % 4 == 0 and not key.startswith(("hips_at", "foot_", "knee_")):
            q = a.reshape(len(a), -1, 4)
            for i in range(1, len(q)):
                q[i] *= np.where(np.sum(q[i] * q[i - 1], 1, keepdims=True) < 0, -1.0, 1.0)
    return out


POSITIONS = ["hips_at", "foot_r", "foot_l"]


def take_travel(data, seconds):
    """Take a walk's way over the ground out of it; returns its speed in metres a second."""
    n = len(data["hips_at"])
    ramp = np.linspace(0.0, 1.0, n)[:, None]
    way = data["hips_at"][-1] - data["hips_at"][0]
    way[1] = 0.0
    for key in POSITIONS:
        data[key] = data[key] - ramp * way
    return float(np.linalg.norm(way) / seconds)


def close_loop(data, blend):
    """Ease the tail into the head, so that the loop has no seam."""
    n = len(data["hips_at"])
    blend = min(blend, n // 4)
    if blend < 2:
        return
    keep = n - blend
    for key, a in data.items():
        tail = a[keep:].copy()
        head = a[:blend].copy()
        w = np.linspace(0.0, 1.0, blend + 1)[:-1]
        w = (w * w * (3 - 2 * w)).reshape((-1,) + (1,) * (a.ndim - 1))
        if key.startswith(("hips_at", "foot_r", "foot_l", "knee_", "toe_")):
            head = tail * (1 - w) + head * w
        else:
            t, h = tail.reshape(blend, -1, 4), head.reshape(blend, -1, 4)
            sign = np.where(np.sum(t * h, 2, keepdims=True) < 0, -1.0, 1.0)
            mixed = t * sign * (1 - w.reshape(-1, 1, 1)) + h * w.reshape(-1, 1, 1)
            head = (mixed / np.linalg.norm(mixed, axis=2, keepdims=True)).reshape(head.shape)
        data[key] = np.concatenate([head, a[blend:keep]])


def pinned(data):
    """Do both feet stay where they are all the way through?"""
    return all(np.max(np.linalg.norm(data[k] - np.median(data[k], 0), axis=1)) < 0.05 for k in ["foot_r", "foot_l"])


def pack(data):
    """The frames as bytes: positions in tenth millimetres and turns as 16 bit, fingers as 8 bit."""
    words = [data["hips_at"] * 10000, data["hips"] * 32767, data["chest"] * 32767, data["head"] * 32767]
    for side in ["r", "l"]:
        words += [data["foot_" + side] * 10000, data["knee_" + side] * 32767, data["footturn_" + side] * 32767,
                  data["toe_" + side][:, None] * 100]
        words += [data[k + side] * 32767 for k in ["clav_", "upper_", "lower_", "hand_"]]
    words = np.clip(np.round(np.concatenate(words, 1)), -32768, 32767).astype(np.int16)
    fingers = np.clip(np.round(np.concatenate([data["fingers_r"], data["fingers_l"]], 1) * 127), -127, 127)
    return words.tobytes(), fingers.astype(np.int8).tobytes(), words.shape[1], fingers.shape[1]


def convert(bind, name, work):
    """One movement, written as <work>/<name>.json and .bin."""
    source, loops, options = CLIPS[name]
    path = os.path.join(LIBRARY, "moves", source + ".fbx")
    if not os.path.exists(path):
        print("MISSING", name, source, flush=True)
        return
    frames, fps = read_frames(path)
    step = max(1, round(fps / RATE))
    data = gather([read_pose(bind, f) for f in frames[::step]])
    rate = fps / step
    if "trim" in options:
        a, b = (int(t * rate) for t in options["trim"])
        data = {k: v[a:b] for k, v in data.items()}
    data = {k: v[:int(MOST * rate)] for k, v in data.items()}
    speed = take_travel(data, (len(data["hips_at"]) - 1) / rate) if options.get("walk") else 0.0
    if loops:
        close_loop(data, int(rate * (0.2 if options.get("walk") else 0.6)))
    words, fingers, wide, fine = pack(data)
    n = len(data["hips_at"])
    planted = not options.get("walk") and pinned(data)
    meta = {"frames": n, "rate": rate, "loops": loops, "speed": speed, "planted": bool(planted),
            "wide": wide, "fine": fine, "ankle": float(bind.ankle), "pelvis": float(bind.pelvis),
            "leg": float(bind.leg)}
    with open(os.path.join(work, name + ".bin"), "wb") as out:
        out.write(words + fingers)
    with open(os.path.join(work, name + ".json"), "w") as out:
        json.dump(meta, out)
    hips = data["hips_at"]
    print("CLIP %-14s %4d frames %5.1f s speed %.2f planted %d hips y %.2f..%.2f z %.2f..%.2f" % (
        name, n, n / rate, speed, planted, hips[:, 1].min(), hips[:, 1].max(), hips[:, 2].min(), hips[:, 2].max()),
        flush=True)


def main():
    args = sys.argv[sys.argv.index("--") + 1:]
    work, wanted = args[0], args[1:] or list(CLIPS)
    os.makedirs(work, exist_ok=True)
    bind = Bind(read_bind())
    print("BOUND", flush=True)
    for name in wanted:
        convert(bind, name, work)


main()
