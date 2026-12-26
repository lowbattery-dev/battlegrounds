"""Soviet-style spring knife: a round ribbed handle with a thumb trigger and guard, and a slim blade that is fired."""
# Real size: handle 135 mm long and 32 mm across, blade 160 mm by 24 mm by 4.5 mm. About 0.33 m overall.
# The knife lies along y where a pistol grip would be held; the right hand is turned on to it with grip_turn.
import os, sys, math
sys.path.insert(0, os.path.dirname(__file__))
from _smg_b import *

g = Gun("ballistic_knife")
AXIS = -0.035                     # height of the handle's and blade's centre line
SIDE = 0.060                      # how far right of the line of sight it lies
PITCH, YAW, ROLL = 14.0, 30.0, 26.0  # how it is turned in the hand, in degrees
BUTT, MOUTH = -0.098, 0.046       # ends of the handle tube
TIP = 0.212
C = (0, 0, AXIS)


def along(y):
    return (0, y, AXIS)


def turned(y0, profile, n=36):
    """A lathe job along the knife: profile is (distance from y0, radius)."""
    return lathe(along(y0), along(y0 + 1.0), profile, n)


# ---------------------------------------------------------------- handle tube with moulded ribs
g.add("body", "steel", bevel(turned(-0.084, [(0, 0.0146), (0.112, 0.0146)]), 0.0005, 1))
ribs = [(0.0, 0.0150)]
for i in range(11):
    at = 0.003 + 0.0080 * i
    ribs += [(at, 0.0150), (at + 0.0012, 0.0166), (at + 0.0046, 0.0166), (at + 0.0058, 0.0150)]
ribs += [(0.0910, 0.0150)]
g.add("body", "rubber_stipple", bevel(turned(-0.076, ribs), 0.0004, 1, 40))
# Butt cap: knurled, with a slot to unscrew it and a lanyard loop.
g.add("body", "steel_grey", bevel(knob(along(-0.092), along(-0.076), 0.0170, 26, 0.0008), 0.0004, 1))
cap = turned(BUTT - 0.004, [(0, 0.0095), (0.004, 0.0142), (0.011, 0.0152)])
cut(cap, box((0, BUTT - 0.004, AXIS), (0.0028, 0.0050, 0.024)))
g.add("body", "steel", bevel(cap, 0.0006, 2))
loop = [(-0.0110, BUTT + 0.001, AXIS - 0.004), (-0.0150, BUTT - 0.010, AXIS - 0.006), (-0.0100, BUTT - 0.020, AXIS - 0.010), (0.0, BUTT - 0.022, AXIS - 0.012),
        (0.0100, BUTT - 0.020, AXIS - 0.010), (0.0150, BUTT - 0.010, AXIS - 0.006), (0.0110, BUTT + 0.001, AXIS - 0.004)]
g.add("body", "steel_grey", tube(loop, 0.0016, n=8))

# ---------------------------------------------------------------- front: collar, cross guard, launch mouth
g.add("body", "steel_grey", bevel(knob(along(0.015), along(0.028), 0.0168, 30, 0.0007), 0.0004, 1))
guard = loft([[(x, y, z) for x, _, z in oval((0, 0, AXIS - 0.004), 0.0185, 0.0300, n=32, power=3.0)] for y in (0.028, 0.0355)])
g.add("body", "steel", bevel(guard, 0.0016, 2))
for z in (AXIS - 0.026, AXIS + 0.018):
    g.add("body", "steel_grey", screw((0, 0.028, z), (0, -1, 0), 0.0032, 0.0008, "hex"))
mouth = turned(0.035, [(0, 0.0150), (0.006, 0.0150), (0.0065, 0.0138), (MOUTH - 0.035, 0.0138)])
cut(mouth, box((0, MOUTH, AXIS), (0.0058, 0.016, 0.0235)))
g.add("body", "steel", bevel(mouth, 0.0006, 2))
g.add("body", "dark", box((0, MOUTH - 0.0075, AXIS), (0.0056, 0.0022, 0.0232)))
# The two latches that hold the blade until the trigger lets the spring go.
for s in (-1, 1):
    g.add("body", "bright", bevel(box((s * 0.0138, 0.0425, AXIS), (0.0028, 0.0090, 0.0060)), 0.0008, 2))
    g.add("body", "steel_grey", screw((s * 0.0150, 0.0215, AXIS), (s, 0, 0), 0.0034, 0.0014, "cross"))

# ---------------------------------------------------------------- thumb trigger, its housing and the safety
top = AXIS + 0.0150
house = prism([(-0.030, top - 0.002), (0.016, top - 0.002), (0.016, top + 0.0060), (0.010, top + 0.0068), (-0.022, top + 0.0040), (-0.030, top + 0.0010)], 0.0076)
cut(house, box((0, -0.004, top + 0.008), (0.0082, 0.034, 0.008)))
g.add("body", "steel", bevel(house, 0.0008, 2))
lever = prism(smooth_path([(-0.020, top + 0.0040), (-0.012, top + 0.0048), (-0.002, top + 0.0062), (0.008, top + 0.0100)], 4) + [(0.0095, top + 0.0128), (0.004, top + 0.0128)]
              + smooth_path([(0.001, top + 0.0100), (-0.008, top + 0.0082), (-0.020, top + 0.0076)], 4), 0.0036)
g.add("trigger", "steel_grey", bevel(lever, 0.0008, 2))
for k in range(4):
    g.add("trigger", "steel", bevel(box((0, -0.017 + 0.0038 * k, top + 0.0079 + 0.0001 * k), (0.0064, 0.0014, 0.0012)), 0.0003, 1))
for s in (-1, 1):
    g.add("body", "bright", screw((s * 0.0076, 0.010, top + 0.0032), (s, 0, 0), 0.0024, 0.0009, "plain"))
g.add("body", "red_paint", disc(-0.0143, -0.084, AXIS, 0.0030, 0.0032, -1, 12))
g.add("body", "steel_grey", disc(-0.0150, -0.010, AXIS, 0.0056, 0.0030, -1), disc(0.0150, -0.010, AXIS, 0.0056, 0.0030, 1))
catch = prism([(-0.026, AXIS - 0.0030), (-0.008, AXIS - 0.0048), (-0.004, AXIS), (-0.008, AXIS + 0.0048), (-0.026, AXIS + 0.0030)], 0.0011, -0.0188)
g.add("body", "steel_grey", bevel(catch, 0.0007, 2))
g.add("body", "white_paint", marks("0  1", 0.00765, -0.012, top + 0.0016, 0.0036))
g.add("body", "white_paint", marks("НРС 3107", -0.00765, -0.011, top + 0.0016, 0.0036))


# ---------------------------------------------------------------- the blade (fired, so it is the projectile)
def cross_cut(y, high, low, thick):
    """Diamond-ground blade: a flat spine, broad flats and a sharp edge underneath."""
    grind = low + (high - low) * 0.46
    return [(-thick * 0.55, y, AXIS + high), (thick * 0.55, y, AXIS + high), (thick, y, AXIS + high - (high - grind) * 0.25), (thick, y, AXIS + grind),
            (0.00012, y, AXIS + low), (-0.00012, y, AXIS + low), (-thick, y, AXIS + grind), (-thick, y, AXIS + high - (high - grind) * 0.25)]


stations = [(MOUTH - 0.006, 0.0105, -0.0105, 0.0023), (0.060, 0.0112, -0.0112, 0.0023), (0.066, 0.0112, -0.0122, 0.0023), (0.130, 0.0114, -0.0124, 0.0022),
            (0.160, 0.0108, -0.0122, 0.0021), (0.176, 0.0086, -0.0112, 0.0017), (0.190, 0.0066, -0.0087, 0.0013), (0.202, 0.0050, -0.0048, 0.0009), (TIP, 0.0034, 0.0022, 0.0002)]
blade = loft([cross_cut(*s) for s in stations])
# Saw teeth on the back of the blade, near the guard.
cut(blade, *[box((0, 0.070 + 0.0068 * k, AXIS + 0.0128), (0.012, 0.0042, 0.0042), (38, 0, 0)) for k in range(8)])
g.add("projectile", "bright", bevel(blade, 0.00025, 1, 25))
for s in (-1, 1):
    fuller = prism([(0.064, AXIS + 0.0030), (0.068, AXIS + 0.0012), (0.150, AXIS + 0.0018), (0.158, AXIS + 0.0040), (0.150, AXIS + 0.0056), (0.068, AXIS + 0.0054)], 0.0002, s * 0.0023)
    g.add("projectile", "steel_grey", fuller)
g.add("projectile", "steel_grey", bevel(box((0, MOUTH + 0.0045, AXIS), (0.0066, 0.0100, 0.0232)), 0.0012, 2))

# The knife is modelled level, then turned as a whole to how it is held: point up and in, the trigger side
# rolled towards the eye. Turning the model (not the hip pose) keeps the blade in view when aiming.
spin = (Matrix.Rotation(math.radians(YAW), 3, "Z") @ Matrix.Rotation(math.radians(PITCH), 3, "X")
        @ Matrix.Rotation(math.radians(-ROLL), 3, "Y"))
middle = Vector(C)
pose = Matrix.Translation(middle + Vector((SIDE, 0, 0))) @ spin.to_4x4() @ Matrix.Translation(-middle)
for objects in g.parts.values():
    for obj in objects:
        obj.data.transform(pose)
g.point("sight_rear", (0, 0.030, 0.046))
g.point("sight_front", (0, 0.180, 0.046))
for name, at in {"muzzle": (0, TIP, AXIS), "grip": (0, -0.035, AXIS), "guard": (0, -0.035, AXIS - 0.017),
                 "load_point": (0, 0.140, AXIS), "trigger_pivot": (0, 0.008, top + 0.004)}.items():
    g.point(name, pose @ Vector(at))

# The right hand: rolled a quarter turn and pitched on to the level handle, then turned with the knife.
# Godot's angles are about x, up and backwards, applied in that order: back, x, up.
hand = (Matrix.Rotation(math.radians(YAW), 3, "Y") @ Matrix.Rotation(math.radians(PITCH), 3, "X") @ Matrix.Rotation(math.radians(ROLL), 3, "Z")
        @ Matrix.Rotation(math.radians(75), 3, "Y") @ Matrix.Rotation(math.radians(-90), 3, "Z")).to_euler("ZXY")
grip_turn = (math.degrees(hand.x), -math.degrees(hand.z), math.degrees(hand.y))
wrist = pose @ Vector((0.065, -0.089, -0.071))        # where the wrist is on the level knife
grip_offset = tuple(wrist - Vector((0.036, -0.112, -0.070)))  # less where the rig puts it
g.finish(1024, hold="NONE", feed="BLADE", chamber="NONE", locks_open=False, eye_relief=0.44, grip_lean=90, guard_half=0.0166, flash=0.0,
    grip_turn=grip_turn, grip_offset=grip_offset, hip_offset=(-0.028 - SIDE, 0.030, 0.052), hip_turn=(-2.0, -3.0, -6.0))
