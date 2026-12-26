"""PM-63 RAK: Polish machine pistol with a moving slide, spoon-shaped muzzle, folding fore-grip and sliding stock. 0.33 m."""
import os, sys, math
sys.path.insert(0, os.path.dirname(__file__))
from parts import *

# Real measurements: 333 mm with the stock in, 152 mm barrel, slide about 31 mm wide, sight radius 260 mm,
# magazine through the grip (9x18).
g = Gun("pm63")
BORE = 0.0470
SIGHT = 0.0860
BACK, NOSE = -0.092, 0.212       # ends of the slide
SPOON = 0.236                    # tip of the muzzle spoon
HALF = 0.0156
SEAM, TOP = 0.0300, 0.0655       # slide: where it meets the frame, and its roof
REAR_Y, FRONT_Y = -0.074, 0.194
LEAN = 11.0
FORE_Y = 0.112                   # the folding grip's pivot


def wire(points, r, n=10, steps=5, up=(1, 0, 0)):
    return sweep(smooth_path(points, steps), round_section(r, n), up=up)


# ---------------------------------------------------------------- slide (moves with every shot)
def cross(y, w=HALF, low=SEAM, top=TOP):
    """Flat sides, a shallow rounded roof."""
    mid = top - 0.0150
    ring = [(-w, y, low), (w, y, low)]
    for i in range(17):
        a = math.pi * i / 16
        ring.append((w * math.copysign(abs(math.cos(a)) ** 0.55, math.cos(a)), y, mid + (top - mid) * abs(math.sin(a)) ** 0.66))
    return ring

slide = loft([cross(BACK, HALF - 0.0020, SEAM + 0.001, TOP - 0.0030), cross(BACK + 0.0040), cross(NOSE - 0.0060), cross(NOSE, HALF - 0.0018, SEAM + 0.001, TOP - 0.0024)])
port = box((HALF, 0.036, 0.0580), (0.020, 0.054, 0.022))
muzzle_hole = rod((0, NOSE - 0.030, BORE), (0, NOSE + 0.010, BORE), 0.0084, n=24)
tunnel = rod((0, -0.010, BORE), (0, NOSE - 0.012, BORE), 0.0098, n=20)
grooves = [box((s * HALF, -0.078 + i * 0.0050, 0.0490), (0.0016, 0.0024, 0.028), (-12, 0, 0)) for i in range(9) for s in (-1, 1)]
# The long flats pressed along the front half.
flats = [bevel(box((s * (HALF + 0.0012), 0.138, 0.0450), (0.0036, 0.105, 0.0100)), 0.0016, 3) for s in (-1, 1)]
cut(slide, port, tunnel, muzzle_hole, *grooves, *flats)
g.add("bolt", "steel", bevel(slide, 0.0007, 2))
g.add("bolt", "dark", box((0, 0.036, 0.047), (HALF * 2 - 0.0034, 0.056, 0.024)), rod((0, NOSE - 0.0300, BORE), (0, NOSE - 0.0290, BORE), 0.0086, n=20))
g.add("bolt", "bright", bevel(box((0.0100, 0.0040, 0.0575), (0.0110, 0.0110, 0.0150)), 0.0016, 2))
g.add("bolt", "steel_grey", bevel(box((HALF + 0.0002, -0.0100, 0.0570), (0.0014, 0.0240, 0.0040)), 0.0005, 1))
for s in (-1, 1):
    g.add("bolt", "steel_grey", screw((s * HALF, 0.078, 0.0375), (s, 0, 0), 0.0024, 0.0008, "plain"))
g.add("bolt", "dark", text("PM-63  RAK  9x18  04216", (-HALF - 0.00005, 0.028, 0.0400), 0.0050, (-1, 0, 0), (0, -1, 0), 0.00005))
# The end plate of the slide: the recoil rod button in a raised ring.
g.add("bolt", "steel", bevel(box((0, BACK - 0.0004, 0.0465), (0.0200, 0.0024, 0.0240)), 0.0010, 2))
g.add("bolt", "steel_grey", screw((0, BACK - 0.0016, 0.0475), (0, -1, 0), 0.0056, 0.0016, "plain"), screw((0, BACK - 0.0016, 0.0375), (0, -1, 0), 0.0024, 0.0008, "slot"))
# The spoon: a tongue reaching out under the bore, scooped on top, which turns the gas downwards.
spoon = loft([oval((0, y, z), w, h, n=28, power=3.0) for y, z, w, h in ((NOSE - 0.006, 0.0345, 0.0140, 0.0070), (NOSE + 0.008, 0.0332, 0.0136, 0.0068),
              (NOSE + 0.018, 0.0340, 0.0122, 0.0052), (SPOON, 0.0375, 0.0078, 0.0028))])
cut(spoon, rod((0, NOSE - 0.004, 0.0455), (0, SPOON + 0.008, 0.0450), 0.0088, n=24))
g.add("bolt", "steel", bevel(spoon, 0.0006, 2))
# Sights ride on the slide: a flip notch at the back, a blade between two cheeks at the front.
g.add("bolt", "steel", bevel(prism([(REAR_Y - 0.010, TOP - 0.001), (REAR_Y + 0.016, TOP - 0.001), (REAR_Y + 0.010, TOP + 0.0080), (REAR_Y - 0.008, TOP + 0.0080)], 0.0092), 0.0008, 2))
for s in (-1, 1):
    g.add("bolt", "steel", bevel(prism([(REAR_Y - 0.0065, TOP + 0.006), (REAR_Y + 0.0070, TOP + 0.006), (REAR_Y + 0.0035, TOP + 0.0135), (REAR_Y - 0.0035, TOP + 0.0135)], 0.0011, s * 0.0083), 0.0004, 2))
blade = box((0, REAR_Y, SIGHT - 0.0062), (0.0136, 0.0028, 0.0124))
cut(blade, bevel(box((0, REAR_Y, SIGHT + 0.0006), (0.0052, 0.01, 0.0090)), 0.0013, 3))
g.add("bolt", "steel", bevel(blade, 0.0004, 2))
g.add("bolt", "steel_grey", rod((-0.0100, REAR_Y - 0.0016, TOP + 0.0090), (0.0100, REAR_Y - 0.0016, TOP + 0.0090), 0.0018, n=12))
g.add("bolt", "steel", bevel(prism([(FRONT_Y - 0.012, TOP - 0.001), (FRONT_Y + 0.012, TOP - 0.001), (FRONT_Y + 0.008, TOP + 0.0055), (FRONT_Y - 0.008, TOP + 0.0055)], 0.0070), 0.0009, 2))
g.add("bolt", "steel_grey", bevel(prism([(FRONT_Y - 0.006, TOP + 0.004), (FRONT_Y + 0.005, TOP + 0.004), (FRONT_Y + 0.0018, SIGHT), (FRONT_Y - 0.0022, SIGHT)], 0.0019), 0.0003, 1))

# ---------------------------------------------------------------- barrel (stays put inside the slide)
g.add("body", "steel_grey", lathe((0, -0.004, BORE), (0, NOSE - 0.031, BORE), [(0, 0.0092), (0.030, 0.0092), (0.032, 0.0078), (NOSE - 0.027, 0.0078), (NOSE - 0.027, 0.0047), (NOSE - 0.050, 0.0047)], 24))
g.add("body", "dark", rod((0, NOSE - 0.050, BORE), (0, NOSE - 0.0315, BORE), 0.0045, n=14))

# ---------------------------------------------------------------- frame
frame = prism([(-0.0780, SEAM), (-0.0780, 0.0140), (-0.0660, 0.0040), (0.0480, 0.0010), (0.0560, 0.0080), (0.0960, 0.0080), (0.1020, -0.0030), (0.1240, -0.0030),
               (0.1340, 0.0100), (0.1700, 0.0180), (0.1760, 0.0240), (0.1760, SEAM)], 0.0142)
cut(frame, box((0, 0.008, 0.000), (0.0090, 0.030, 0.014)))
# The slot in the underside that takes the fore-grip when it is folded.
cut(frame, box((0, 0.150, 0.014), (0.0180, 0.046, 0.010)))
g.add("body", "steel", bevel(frame, 0.0009, 2))
for s in (-1, 1):
    g.add("body", "steel", bevel(box((s * 0.0144, 0.049, SEAM - 0.0016), (0.0018, 0.250, 0.0030)), 0.0007, 2))
    for y, z, r in ((-0.066, 0.0200, 0.0030), (-0.016, 0.0140, 0.0026), (0.028, 0.0140, 0.0032), (0.074, 0.0170, 0.0024), (0.160, 0.0230, 0.0028)):
        g.add("body", "steel_grey", screw((s * 0.0142, y, z), (s, 0, 0), r, 0.0009, "plain"))
bow = sweep([(0, y, z) for y, z in smooth_path([(-0.0180, -0.0060), (-0.0165, -0.0230), (-0.0070, -0.0300), (0.0220, -0.0300), (0.0400, -0.0250), (0.0480, -0.0130), (0.0500, 0.0030)], 6)], flat_section(0.0100, 0.0028))
g.add("body", "steel", bevel(bow, 0.0006, 2))
g.add("trigger", "steel_grey", trigger(0.0, 0.006, -0.0210, 0.0034))
# Safety lever on the left above the grip, with its two marks.
g.add("body", "steel_grey", screw((-0.0142, -0.0480, 0.0170), (-1, 0, 0), 0.0046, 0.0022, "slot"))
g.add("body", "steel_grey", bevel(prism([(-0.049, 0.0140), (-0.046, 0.0200), (-0.030, 0.0185), (-0.028, 0.0160), (-0.031, 0.0135)], 0.0010, -0.0170), 0.0005, 2))
for words, y in (("Z", -0.0270), ("O", -0.0600)):
    g.add("body", "white_paint", text(words, (-0.01425, y, 0.0215), 0.0048, (-1, 0, 0), (0, -1, 0), 0.00005))

# ---------------------------------------------------------------- grip with ribbed plastic sides
a = math.radians(LEAN)
down, ahead = Vector((0, -math.sin(a), -math.cos(a))), Vector((0, math.cos(a), -math.sin(a)))
top = Vector((0, -0.0420, 0.0100))
GRIP_LENGTH = 0.098
def section(t, w, front, back, power=3.6):
    c = top + down * t + ahead * ((front - back) / 2)
    d = (front + back) / 2
    ring = []
    for i in range(32):
        q = math.tau * i / 32
        cc, ss = math.cos(q), math.sin(q)
        ring.append(tuple(Vector((w * math.copysign(abs(cc) ** (2 / power), cc), 0, 0)) + c + ahead * (d * math.copysign(abs(ss) ** (2 / power), ss))))
    return ring
def on_grip(t, f, x=0.0):
    p = top + down * t + ahead * f
    return (x, p.y, p.z)
steel = loft([section(-0.004, 0.0130, 0.0240, 0.0262), section(0.020, 0.0120, 0.0215, 0.0232), section(GRIP_LENGTH - 0.010, 0.0122, 0.0222, 0.0242), section(GRIP_LENGTH, 0.0136, 0.0240, 0.0262)])
g.add("body", "steel", bevel(steel, 0.0009, 2, 40))
for s in (-1, 1):
    plate = prism([(on_grip(t, f)[1], on_grip(t, f)[2]) for t, f in ((0.014, 0.0165), (0.026, 0.0196), (0.052, 0.0180), (0.084, 0.0200), (0.090, 0.0165), (0.090, -0.0190), (0.084, -0.0220), (0.030, -0.0204), (0.014, -0.0180))], 0.0030, s * 0.0124)
    g.add("body", "polymer_ribs", bevel(plate, 0.0018, 3))
    g.add("body", "steel_grey", screw(on_grip(0.052, 0.0, s * 0.0154), (s, 0, 0), 0.0038, 0.0010, "slot"))
g.add("body", "steel_grey", bevel(sweep(smooth_path([on_grip(0.092, -0.0250), on_grip(0.100, -0.0300), on_grip(0.108, -0.0280)], 5), flat_section(0.0100, 0.0036)), 0.0009, 2))

# ---------------------------------------------------------------- folding fore-grip, swung down
g.add("body", "steel_grey", rod((-0.0150, FORE_Y, 0.0030), (0.0150, FORE_Y, 0.0030), 0.0050, n=18))
for s in (-1, 1):
    g.add("body", "steel_grey", screw((s * 0.0150, FORE_Y, 0.0030), (s, 0, 0), 0.0036, 0.0012, "slot"))
g.add("body", "steel", bevel(box((0, FORE_Y, -0.0100), (0.0190, 0.0240, 0.0190)), 0.0030, 3))
fore = loft([oval((0, FORE_Y + dy, z), w, d, n=32, power=2.8, tilt=90) for z, dy, w, d in ((-0.0170, 0.0, 0.0118, 0.0140), (-0.0240, 0.0, 0.0125, 0.0152),
             (-0.0450, 0.0006, 0.0116, 0.0138), (-0.0700, 0.0010, 0.0124, 0.0150), (-0.0880, 0.0012, 0.0134, 0.0168), (-0.0920, 0.0012, 0.0122, 0.0152))])
for z in (-0.036, -0.047, -0.058, -0.069):
    cut(fore, *[rod((-0.02, FORE_Y + 0.0165, z), (0.02, FORE_Y + 0.0165, z), 0.0034, n=12)])
g.add("body", "polymer", bevel(fore, 0.0008, 2, 40))

# ---------------------------------------------------------------- sliding stock, pushed in, its shoulder piece down
for s in (-1, 1):
    x = s * 0.0163
    g.add("body", "steel", bevel(box((x, 0.000, 0.0225), (0.0030, 0.186, 0.0080)), 0.0010, 2))
    g.add("body", "steel", bevel(box((s * 0.0160, 0.066, 0.0225), (0.0042, 0.0100, 0.0120)), 0.0011, 2))
    g.add("body", "steel", bevel(box((s * 0.0160, -0.058, 0.0225), (0.0042, 0.0100, 0.0120)), 0.0011, 2))
    g.add("body", "steel_grey", screw((s * 0.0178, -0.0920, 0.0225), (s, 0, 0), 0.0042, 0.0014, "slot"))
g.add("body", "steel", rod((-0.0178, BACK - 0.0010, 0.0225), (0.0178, BACK - 0.0010, 0.0225), 0.0044, n=16))
butt = prism(smooth_path([(-0.0935, 0.0260), (-0.0975, 0.0140), (-0.0975, -0.0250), (-0.0925, -0.0450)], 5) + smooth_path([(-0.0875, -0.0430), (-0.0915, -0.0240), (-0.0915, 0.0100), (-0.0880, 0.0240)], 5), 0.0150)
cut(butt, bevel(box((0, -0.094, -0.016), (0.0170, 0.020, 0.034)), 0.0075, 3))
g.add("body", "steel", bevel(butt, 0.0012, 2))

# ---------------------------------------------------------------- magazine
MAG = dict(y=-0.0426, z_top=0.0190, length=0.150, lean=-LEAN)
body, plate = magazine(MAG["y"], MAG["z_top"], MAG["length"], depth=0.0142, half=0.0090, lean=MAG["lean"], ribs=((-0.45, 0.05), (0.30, 0.66)), flare=0.0022)
g.add("magazine", "steel", body)
g.add("magazine", "steel_grey", plate)
for i in range(4):
    y, z = magazine_end(MAG["y"], MAG["z_top"], MAG["length"], lean=MAG["lean"], t=0.108 + i * 0.010)
    g.add("magazine", "dark", rod((-0.0091, y - 0.0068, z), (-0.0087, y - 0.0068, z), 0.0018, n=10))
for s in (-1, 1):
    g.add("magazine", "steel_grey", bevel(box((s * 0.0068, -0.0448, 0.0212), (0.0028, 0.0220, 0.0046), (0, s * -22, 0)), 0.0005, 1))
cartridge(g, "magazine", (0.0, -0.0540, 0.0218), "9x18")
cartridge(g, "round", (0.0, 0.0, 0.0), "9x18")

base_y, base_z = magazine_end(MAG["y"], MAG["z_top"], MAG["length"], lean=MAG["lean"], t=MAG["length"])
for name, at in {"sight_rear": (0, REAR_Y, SIGHT), "sight_front": (0, FRONT_Y, SIGHT), "muzzle": (0, NOSE, BORE), "port": (0.018, 0.038, 0.062), "handle": (0, -0.060, 0.058),
                 "grip": on_grip(0.046, 0.0), "guard": (0, FORE_Y, -0.052), "load_point": (0, base_y, base_z), "trigger_pivot": (0, 0.002, 0.008)}.items():
    g.point(name, at)
g.finish(1024, hold="FOREGRIP", feed="GRIP", chamber="SLIDE", handle_pull=(0, -0.052, 0), load_way=(0, -math.sin(a), -math.cos(a)),
    bolt_travel=0.052, locks_open=True, eye_relief=0.26, grip_lean=LEAN, guard_half=0.0128, flash=0.7, brass=1)
