"""MAC-11: a small stamped box in .380, magazine through the grip, threaded muzzle, wire stock slid in. 0.25 m."""
import os, sys, math
sys.path.insert(0, os.path.dirname(__file__))
from parts import *

# Real measurements: 248 mm with the stock in, 129 mm barrel (most of it inside), receiver about 36 mm wide,
# cocking knob on top, sights about 188 mm apart.
g = Gun("mac11")
BORE = 0.0470
SIGHT = 0.0960
BACK, NOSE = -0.076, 0.130       # ends of the receiver
MUZZLE = 0.168
HALF = 0.0180
SEAM, TOP = 0.0225, 0.0690       # where the upper meets the lower, and the roof
REAR_Y, FRONT_Y = -0.066, 0.118
KNOB_Y = 0.056
LEAN = 7.0


def wire(points, r, n=10, steps=5, up=(1, 0, 0)):
    return sweep(smooth_path(points, steps), round_section(r, n), up=up)


# ---------------------------------------------------------------- upper receiver: a folded sheet, flat on top
def cross(y, w=HALF, low=SEAM, top=TOP):
    """Square at the bottom, the top corners folded round."""
    r = 0.0085
    ring = [(-w, y, low), (w, y, low)]
    for x0, from_a in ((w - r, 0.0), (-w + r, 90.0)):
        for i in range(7):
            a = math.radians(from_a + i * 15.0)
            ring.append((x0 + r * math.cos(a), y, top - r + r * math.sin(a)))
    return ring

upper = loft([cross(BACK), cross(NOSE)])
port = box((HALF, 0.030, 0.0530), (0.020, 0.058, 0.020))
port_top = box((0.0100, 0.030, TOP), (0.014, 0.058, 0.012))
slot = box((0, 0.040, TOP), (0.0056, 0.104, 0.014))
cut(upper, port, port_top, slot)
g.add("body", "steel", bevel(upper, 0.0010, 2))
g.add("body", "dark", box((0, 0.034, 0.047), (HALF * 2 - 0.0036, 0.114, 0.032)))
# The end caps welded in, the folded lip along the seam and the stiffening panels.
g.add("body", "steel", bevel(loft([cross(NOSE - 0.0005, HALF + 0.0007, SEAM, TOP + 0.0007), cross(NOSE + 0.0035, HALF - 0.0004, SEAM + 0.001, TOP - 0.0004)]), 0.0008, 2))
g.add("body", "steel", bevel(loft([cross(BACK - 0.0035, HALF - 0.0012, SEAM + 0.001, TOP - 0.0012), cross(BACK + 0.0005, HALF + 0.0007, SEAM, TOP + 0.0007)]), 0.0008, 2))
for s in (-1, 1):
    g.add("body", "steel", bevel(box((s * (HALF + 0.0002), 0.027, SEAM + 0.0014), (0.0022, 0.202, 0.0030)), 0.0008, 2))
    g.add("body", "steel", bevel(box((s * (HALF + 0.0001), 0.094, 0.0455), (0.0018, 0.052, 0.0200)), 0.0008, 2))
    for y, z in ((-0.068, 0.031), (-0.068, 0.056), (-0.012, 0.0285), (0.072, 0.0285), (0.122, 0.056), (0.122, 0.031)):
        g.add("body", "steel_grey", screw((s * (HALF + (0.0008 if y > 0.07 and y < 0.12 else 0.0)), y, z), (s, 0, 0), 0.0028, 0.0008, "plain"))
g.add("body", "dark", text("M-11/.380", (-HALF - 0.00105, 0.094, 0.0500), 0.0052, (-1, 0, 0), (0, -1, 0), 0.00005))
g.add("body", "dark", text("MC 30716", (-HALF - 0.00105, 0.094, 0.0420), 0.0050, (-1, 0, 0), (0, -1, 0), 0.00005))

# The back plate seen over the grip: a welded rim, two spot welds and the stock latch button.
g.add("body", "steel", bevel(box((0, BACK - 0.0042, 0.0455), (0.0240, 0.0022, 0.0300)), 0.0010, 2))
g.add("body", "steel_grey", screw((0, BACK - 0.0052, 0.0490), (0, -1, 0), 0.0058, 0.0016, "slot"), screw((-0.0070, BACK - 0.0052, 0.0365), (0, -1, 0), 0.0022, 0.0007, "plain"), screw((0.0070, BACK - 0.0052, 0.0365), (0, -1, 0), 0.0022, 0.0007, "plain"))
# A long pressed rib down the rear half of each side.
for s in (-1, 1):
    g.add("body", "steel", bevel(box((s * (HALF + 0.0001), 0.000 if s < 0 else -0.032, 0.0520), (0.0022, 0.118 if s < 0 else 0.054, 0.0060)), 0.0010, 3))

# ---------------------------------------------------------------- sights: a peep on a pressed tab, a post between two
tab = prism([(REAR_Y - 0.0070, TOP - 0.001), (REAR_Y + 0.0130, TOP - 0.001), (REAR_Y + 0.0025, TOP + 0.0130), (REAR_Y - 0.0030, TOP + 0.0130)], 0.0090)
g.add("body", "steel", bevel(tab, 0.0008, 2))
for part in peep(REAR_Y, SIGHT, hole=0.0036, outer=0.0082, thick=0.0028, base=TOP + 0.0100):
    g.add("body", "steel", part)
for s in (-1, 1):
    cheek = prism([(REAR_Y - 0.0050, TOP + 0.010), (REAR_Y + 0.0060, TOP + 0.010), (REAR_Y + 0.0020, SIGHT + 0.0050), (REAR_Y - 0.0030, SIGHT + 0.0050)], 0.0010, s * 0.0103)
    g.add("body", "steel", bevel(cheek, 0.0005, 2))
g.add("body", "steel", bevel(box((0, FRONT_Y, TOP + 0.0030), (0.0200, 0.0180, 0.0062)), 0.0016, 2))
for s in (-1, 1):
    ear = prism([(FRONT_Y - 0.0080, TOP + 0.004), (FRONT_Y + 0.0090, TOP + 0.004), (FRONT_Y + 0.0035, SIGHT + 0.0030), (FRONT_Y - 0.0035, SIGHT + 0.0030)], 0.0011, s * 0.0088)
    g.add("body", "steel", bevel(ear, 0.0005, 2))
g.add("body", "steel_grey", rod((0, FRONT_Y, TOP + 0.005), (0, FRONT_Y, TOP + 0.012), 0.0034, n=14), rod((0, FRONT_Y, TOP + 0.011), (0, FRONT_Y, SIGHT), 0.0018, 0.0014, n=14))

# ---------------------------------------------------------------- threaded muzzle
thread = [(0, 0.0112), (0.006, 0.0112), (0.007, 0.0086), (0.011, 0.0086)]
for i in range(9):
    d = 0.012 + i * 0.0027
    thread += [(d, 0.0098), (d + 0.0016, 0.0098), (d + 0.0021, 0.0086), (d + 0.0026, 0.0086)]
thread += [(MUZZLE - NOSE - 0.0030, 0.0092), (MUZZLE - NOSE, 0.0084), (MUZZLE - NOSE, 0.0047), (MUZZLE - NOSE - 0.020, 0.0047)]
g.add("body", "steel", lathe((0, NOSE, BORE), (0, MUZZLE, BORE), thread, 28))
g.add("body", "dark", rod((0, MUZZLE - 0.019, BORE), (0, MUZZLE - 0.001, BORE), 0.0046, n=16))
g.add("body", "steel_grey", knob((0, NOSE + 0.0032, BORE), (0, NOSE + 0.0085, BORE), 0.0135, 12, 0.0012))

# ---------------------------------------------------------------- lower receiver and the squared trigger guard
lower = prism([(BACK, SEAM), (BACK, 0.0040), (BACK + 0.012, -0.0040), (0.0480, -0.0040), (0.0560, 0.0030), (NOSE, 0.0050), (NOSE, SEAM)], HALF - 0.0008)
cut(lower, box((0, 0.010, -0.004), (0.0090, 0.030, 0.016)))
g.add("body", "steel", bevel(lower, 0.0010, 2))
bow = sweep([(0, -0.0165, -0.0030), (0, -0.0165, -0.0275), (0, -0.0125, -0.0315), (0, 0.0410, -0.0315), (0, 0.0455, -0.0270), (0, 0.0465, -0.0030)], flat_section(0.0120, 0.0024))
g.add("body", "steel", bevel(bow, 0.0006, 2))
g.add("trigger", "steel_grey", trigger(0.0, 0.004, -0.0230, 0.0036))
# Safety tab in front of the trigger, the selector on the left and the frame pins.
g.add("body", "bright", bevel(box((0, 0.0350, -0.0055), (0.0060, 0.0090, 0.0050)), 0.0012, 2))
for i in range(3):
    g.add("body", "dark", box((0, 0.0325 + i * 0.0025, -0.0081), (0.0050, 0.0008, 0.0004)))
g.add("body", "steel_grey", screw((-HALF + 0.0008, 0.0400, 0.0105), (-1, 0, 0), 0.0048, 0.0018, "slot"))
g.add("body", "steel_grey", bevel(box((-HALF - 0.0006, 0.0325, 0.0105), (0.0020, 0.0140, 0.0042)), 0.0008, 2))
for words, y in (("S", 0.0530), ("F", 0.0285)):
    g.add("body", "white_paint", text(words, (-HALF + 0.00075, y, 0.0170), 0.0050, (-1, 0, 0), (0, -1, 0), 0.00005))
for y, z, r in ((-0.0100, 0.0110, 0.0030), (0.0120, 0.0140, 0.0030), (-0.0600, 0.0120, 0.0034), (0.1150, 0.0130, 0.0042)):
    for s in (-1, 1):
        g.add("body", "steel_grey", screw((s * (HALF - 0.0008), y, z), (s, 0, 0), r, 0.0009, "plain"))

# ---------------------------------------------------------------- grip with its side plates
a = math.radians(LEAN)
down, ahead = Vector((0, -math.sin(a), -math.cos(a))), Vector((0, math.cos(a), -math.sin(a)))
top = Vector((0, -0.0400, 0.0050))
GRIP_LENGTH = 0.096
def section(t, w, front, back, power=4.0):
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
frame = loft([section(-0.004, 0.0150, 0.0236, 0.0250), section(0.018, 0.0136, 0.0222, 0.0232), section(GRIP_LENGTH - 0.012, 0.0136, 0.0228, 0.0232), section(GRIP_LENGTH, 0.0150, 0.0246, 0.0250)])
g.add("body", "steel", bevel(frame, 0.0009, 2, 40))
for s in (-1, 1):
    plate = prism([(on_grip(t, f)[1], on_grip(t, f)[2]) for t, f in ((0.018, 0.0170), (0.026, 0.0200), (0.078, 0.0206), (0.086, 0.0170), (0.086, -0.0172), (0.078, -0.0206), (0.026, -0.0200), (0.018, -0.0170))], 0.0022, s * 0.0138)
    g.add("body", "polymer_stipple", bevel(plate, 0.0015, 3))
    for t in (0.027, 0.077):
        g.add("body", "steel_grey", screw(on_grip(t, 0.0, s * 0.0158), (s, 0, 0), 0.0030, 0.0009, "slot"))
# Grooves down the front strap, and the magazine catch at the heel.
for i in range(9):
    g.add("body", "steel", bevel(sweep([on_grip(0.030 + i * 0.0064, 0.0232, -0.0090), on_grip(0.030 + i * 0.0064, 0.0232, 0.0090)], flat_section(0.0024, 0.0020), up=tuple(down)), 0.0006, 1))
g.add("body", "steel_grey", bevel(sweep(smooth_path([on_grip(0.090, -0.0240), on_grip(0.098, -0.0285), on_grip(0.106, -0.0270)], 5), flat_section(0.0110, 0.0034)), 0.0009, 2))

# ---------------------------------------------------------------- wire stock, pushed in
for s in (-1, 1):
    x = s * (HALF - 0.0004)
    g.add("body", "steel_grey", rod((x, BACK - 0.0100, 0.0130), (x, 0.0700, 0.0130), 0.0034, n=12))
    g.add("body", "steel", bevel(box((s * (HALF - 0.0006), BACK + 0.006, 0.0130), (0.0050, 0.0140, 0.0105)), 0.0014, 2))
    g.add("body", "steel", bevel(box((s * (HALF - 0.0006), 0.045, 0.0130), (0.0046, 0.0090, 0.0100)), 0.0012, 2))
# The folding shoulder piece, turned down behind the grip.
butt = sweep(smooth_path([(-0.0176, BACK - 0.0100, 0.0130), (-0.0180, BACK - 0.0125, -0.0100), (-0.0165, BACK - 0.0125, -0.0420), (-0.0090, BACK - 0.0125, -0.0490),
                          (0.0090, BACK - 0.0125, -0.0490), (0.0165, BACK - 0.0125, -0.0420), (0.0180, BACK - 0.0125, -0.0100), (0.0176, BACK - 0.0100, 0.0130)], 6), round_section(0.0036, 10), up=(0, 1, 0))
g.add("body", "steel", butt)
g.add("body", "steel", bevel(box((0, BACK - 0.0125, -0.0405), (0.0330, 0.0046, 0.0130)), 0.0016, 2))
g.add("body", "steel", rod((-0.0200, BACK - 0.0100, 0.0130), (0.0200, BACK - 0.0100, 0.0130), 0.0040, n=14))

# ---------------------------------------------------------------- the webbing hand strap under the muzzle
g.add("body", "steel_grey", bevel(box((0, 0.1215, 0.0030), (0.0200, 0.0100, 0.0050)), 0.0012, 2))
strap = smooth_path([(0, 0.1180, 0.0020), (0, 0.1120, -0.0180), (0, 0.1150, -0.0420), (0, 0.1280, -0.0520), (0, 0.1390, -0.0420), (0, 0.1360, -0.0180), (0, 0.1250, 0.0020)], 6)
g.add("body", "rubber_ribs", bevel(sweep(strap, flat_section(0.0260, 0.0046)), 0.0012, 2))
g.add("body", "steel_grey", bevel(box((0, 0.1125, -0.0230), (0.0260, 0.0050, 0.0075), (-6, 0, 0)), 0.0010, 2))

# ---------------------------------------------------------------- bolt in the port and the cocking knob on top
g.add("bolt", "bright", bevel(box((0.0080, 0.030, 0.0515), (0.0170, 0.070, 0.0270)), 0.0034, 3))
g.add("bolt", "steel_grey", bevel(box((0.0166, 0.054, 0.0515), (0.0012, 0.0070, 0.0180)), 0.0004, 1))
g.add("bolt", "dark", box((0.01670, 0.022, 0.0570), (0.0003, 0.040, 0.0012)))
stem = bevel(box((0, KNOB_Y, TOP + 0.0010), (0.0048, 0.0130, 0.0090)), 0.0008, 1)
cap = knob((0, KNOB_Y, TOP + 0.0040), (0, KNOB_Y, TOP + 0.0165), 0.0125, 20, 0.0009)
cut(cap, box((0, KNOB_Y, TOP + 0.0165), (0.0076, 0.040, 0.0170)))
g.add("handle", "steel_grey", stem, bevel(cap, 0.0006, 1, 50))

# ---------------------------------------------------------------- magazine
MAG = dict(y=-0.0396, z_top=0.0140, length=0.156, lean=-LEAN)
body, plate = magazine(MAG["y"], MAG["z_top"], MAG["length"], depth=0.0150, half=0.0092, lean=MAG["lean"], ribs=((-0.45, 0.05), (0.30, 0.66)), flare=0.0020)
g.add("magazine", "steel", body)
g.add("magazine", "steel_grey", plate)
for i in range(4):
    y, z = magazine_end(MAG["y"], MAG["z_top"], MAG["length"], lean=MAG["lean"], t=0.106 + i * 0.012)
    g.add("magazine", "dark", rod((-0.0093, y - 0.0072, z), (-0.0089, y - 0.0072, z), 0.0019, n=10))
for s in (-1, 1):
    g.add("magazine", "steel_grey", bevel(box((s * 0.0070, -0.0420, 0.0162), (0.0028, 0.0230, 0.0048), (0, s * -22, 0)), 0.0005, 1))
cartridge(g, "magazine", (0.0, -0.0520, 0.0168), ".32")
cartridge(g, "round", (0.0, 0.0, 0.0), ".32")

base_y, base_z = magazine_end(MAG["y"], MAG["z_top"], MAG["length"], lean=MAG["lean"], t=MAG["length"])
for name, at in {"sight_rear": (0, REAR_Y, SIGHT), "sight_front": (0, FRONT_Y, SIGHT), "muzzle": (0, MUZZLE, BORE), "port": (0.019, 0.035, 0.058), "handle": (0, KNOB_Y, TOP + 0.014),
                 "grip": on_grip(0.046, 0.0), "guard": (0, 0.122, -0.030), "load_point": (0, base_y, base_z), "trigger_pivot": (0, 0.002, 0.006)}.items():
    g.point(name, at)
g.finish(1024, hold="PISTOL", feed="GRIP", chamber="HANDLE_TOP", handle_pull=(0, -0.052, 0), load_way=(0, -math.sin(a), -math.cos(a)),
    bolt_travel=0.050, locks_open=False, eye_relief=0.24, grip_lean=LEAN, guard_half=0.0180, flash=0.7, brass=1)
