"""Uzi: stamped 9 mm submachine gun, magazine through the grip, metal stock folded under the back. 0.47 m."""
import os, sys, math
sys.path.insert(0, os.path.dirname(__file__))
from parts import *

# Real measurements: 470 mm folded, 260 mm barrel (mostly inside the receiver), receiver about 37 mm wide,
# sight radius 309 mm, 32-round magazine straight through the grip.
g = Gun("uzi")
BORE = 0.048
SIGHT = 0.1100
BACK, NOSE = -0.142, 0.214       # ends of the receiver
MUZZLE = 0.298
HALF = 0.0184
LOW, TOP = 0.0180, 0.0780
REAR_Y, FRONT_Y = -0.116, 0.190
LEAN = 9.0


def wire(points, r, n=10, steps=5, up=(1, 0, 0)):
    return sweep(smooth_path(points, steps), round_section(r, n), up=up)


# ---------------------------------------------------------------- receiver: a pressed box with a rounded back and a lid
def cross(y, w=HALF, low=LOW, top=TOP):
    return oval((0, y, (low + top) / 2), w, (top - low) / 2, n=40, power=9.0)

shell = loft([cross(BACK, HALF - 0.0016, LOW + 0.0016, TOP - 0.0016), cross(BACK + 0.0025), cross(NOSE - 0.002), cross(NOSE, HALF - 0.001, LOW + 0.001, TOP - 0.001)])
port = box((HALF, 0.044, 0.0600), (0.016, 0.062, 0.022))
knob_slot = box((0, 0.047, TOP), (0.0052, 0.128, 0.016))
cut(shell, port, knob_slot)
g.add("body", "steel", bevel(shell, 0.0008, 2))
g.add("body", "dark", box((0, 0.047, 0.059), (HALF * 2 - 0.0036, 0.135, 0.030)))
# The stamped lid: a raised strip on each side of the slot, and the fold lines where it meets the box.
for s in (-1, 1):
    g.add("body", "steel", bevel(box((s * 0.0086, 0.036, TOP + 0.0004), (0.0064, 0.296, 0.0020)), 0.0009, 2))
    g.add("body", "dark", box((s * (HALF + 0.00005), 0.036, 0.0732), (0.0003, 0.330, 0.0007)))
# Pressed ribs: two long ones forward of the grip, a raised panel behind.
for s in (-1, 1):
    for z in (0.0350, 0.0455):
        y0 = 0.090 if s > 0 else -0.010
        g.add("body", "steel", bevel(box((s * (HALF + 0.0002), (y0 + 0.196) / 2, z), (0.0028, 0.196 - y0, 0.0058)), 0.0013, 3))
    g.add("body", "steel", bevel(box((s * (HALF + 0.0002), -0.082, 0.0470), (0.0022, 0.086, 0.0300)), 0.0010, 2))
    for y, z in ((-0.135, 0.066), (-0.135, 0.028), (-0.029, 0.026), (0.022, 0.026), (0.080, 0.026), (0.205, 0.066)):
        g.add("body", "steel_grey", screw((s * HALF, y, z), (s, 0, 0), 0.0027, 0.0008, "plain"))
# The ejection port's folded rim.
for dy in (-0.0335, 0.0335):
    g.add("body", "steel", bevel(box((HALF, 0.044 + dy, 0.0600), (0.0020, 0.0040, 0.0260)), 0.0007, 2))
for dz in (-0.0125, 0.0125):
    g.add("body", "steel", bevel(box((HALF, 0.044, 0.0600 + dz), (0.0020, 0.0710, 0.0030)), 0.0007, 2))
g.add("body", "dark", text("UZ 048217  9x19", (-HALF - 0.00148, -0.080, 0.0520), 0.0054, (-1, 0, 0), (0, -1, 0), 0.00005))
# The receiver cover catch behind the lid.
g.add("body", "steel_grey", bevel(box((0, -0.0650, TOP + 0.0015), (0.0110, 0.0130, 0.0032)), 0.0011, 2))
for i in range(4):
    g.add("body", "dark", box((0, -0.0690 + i * 0.0028, TOP + 0.0032), (0.0094, 0.0009, 0.0005)))

# ---------------------------------------------------------------- sights inside their folded-steel guards
def wing(y, x, peak, long):
    side = prism([(y - long, TOP - 0.002), (y + long, TOP - 0.002), (y + long * 0.48, peak - 0.004), (y + long * 0.28, peak), (y - long * 0.28, peak), (y - long * 0.48, peak - 0.004)], 0.0013, x)
    return bevel(side, 0.0006, 2)
for y, long in ((REAR_Y, 0.024), (FRONT_Y, 0.022)):
    for s in (-1, 1):
        w = wing(y, s * 0.0124, SIGHT + 0.0070, long)
        w = turn(w, -s * 0.0, "Y")
        g.add("body", "steel", w)
    g.add("body", "steel", bevel(box((0, y, TOP + 0.0022), (0.0262, long * 1.9, 0.0048)), 0.0010, 2))
# Rear: the flip aperture and its other leaf lying flat.
for part in peep(REAR_Y, SIGHT, hole=0.0036, outer=0.0074, thick=0.0026, base=TOP + 0.004):
    g.add("body", "steel_grey", part)
g.add("body", "steel_grey", bevel(box((0, REAR_Y - 0.0098, TOP + 0.0058), (0.0110, 0.0140, 0.0026)), 0.0005, 2))
g.add("body", "steel_grey", rod((-0.0124, REAR_Y - 0.0018, TOP + 0.0070), (0.0124, REAR_Y - 0.0018, TOP + 0.0070), 0.0019, n=12))
# Front: a post on a threaded base.
g.add("body", "steel_grey", knob((0, FRONT_Y, TOP + 0.0040), (0, FRONT_Y, TOP + 0.0110), 0.0062, 12, 0.0005))
g.add("body", "steel_grey", rod((0, FRONT_Y, TOP + 0.0100), (0, FRONT_Y, SIGHT), 0.0018, 0.0014, n=14))

# ---------------------------------------------------------------- barrel nut and barrel
g.add("body", "steel", lathe((0, NOSE - 0.004, BORE), (0, NOSE + 0.008, BORE), [(0, 0.0196), (0.011, 0.0196), (0.012, 0.0182)], 32))
g.add("body", "steel", knob((0, NOSE + 0.0075, BORE), (0, NOSE + 0.0330, BORE), 0.0182, 16, 0.0022))
g.add("body", "steel_grey", lathe((0, NOSE + 0.032, BORE), (0, NOSE + 0.040, BORE), [(0, 0.0140), (0.006, 0.0140), (0.008, 0.0110)], 28))
g.add("body", "steel", lathe((0, NOSE + 0.036, BORE), (0, MUZZLE, BORE), [(0, 0.0104), (MUZZLE - NOSE - 0.038, 0.0100), (MUZZLE - NOSE - 0.036, 0.0090), (MUZZLE - NOSE - 0.036, 0.0047), (MUZZLE - NOSE - 0.060, 0.0047)], 28))
g.add("body", "dark", rod((0, MUZZLE - 0.024, BORE), (0, MUZZLE - 0.001, BORE), 0.0046, n=16))
# The catch that stops the barrel nut turning.
g.add("body", "steel_grey", bevel(box((0, NOSE + 0.0020, TOP - 0.0090), (0.0070, 0.0180, 0.0036)), 0.0010, 2))

# ---------------------------------------------------------------- plastic fore-end with its grooves
def fore(y, w, bottom, power=4.0):
    return oval((0, y, (LOW + 0.004 + bottom) / 2), w, (LOW + 0.004 - bottom) / 2, n=36, power=power)
hand = loft([fore(0.0600, 0.0180, -0.0050), fore(0.0640, 0.0196, -0.0100), fore(0.0900, 0.0204, -0.0125), fore(0.1500, 0.0204, -0.0122), fore(0.1790, 0.0198, -0.0105), fore(0.1840, 0.0182, -0.0060)])
for s in (-1, 1):
    for z in (-0.0030, 0.0055):
        cut(hand, bevel(box((s * 0.0206, 0.122, z), (0.0030, 0.094, 0.0034)), 0.0014, 3))
g.add("body", "polymer", bevel(hand, 0.0010, 2, 40))
g.add("body", "dark", box((0, 0.122, -0.0127), (0.0007, 0.108, 0.0006)))
for y in (0.072, 0.172):
    for s in (-1, 1):
        g.add("body", "steel_grey", screw((s * 0.0202, y, 0.0100), (s, 0, 0), 0.0033, 0.0010, "slot"))
# Front sling loop on the left.
g.add("body", "steel_grey", wire([(-0.0184, 0.196, 0.040), (-0.0262, 0.196, 0.038), (-0.0280, 0.196, 0.022), (-0.0230, 0.196, 0.012), (-0.0170, 0.196, 0.022)], 0.0015, 8, 5, (0, 1, 0)))

# ---------------------------------------------------------------- trigger group and grip
a = math.radians(LEAN)
down, ahead = Vector((0, -math.sin(a), -math.cos(a))), Vector((0, math.cos(a), -math.sin(a)))
top = Vector((0, -0.0445, 0.0150))
GRIP_LENGTH = 0.104
def section(t, w, front, back, power=4.2):
    """A slice of the grip t metres down it; front and back are measured from its axis."""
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
frame = loft([section(-0.004, 0.0158, 0.0270, 0.0270), section(0.030, 0.0150, 0.0252, 0.0252), section(GRIP_LENGTH - 0.012, 0.0150, 0.0258, 0.0258), section(GRIP_LENGTH, 0.0156, 0.0268, 0.0268)])
g.add("body", "steel", bevel(frame, 0.0009, 2, 40))
# The two plastic side plates, checkered, each with its screw.
for s in (-1, 1):
    plate = prism([(on_grip(t, f)[1], on_grip(t, f)[2]) for t, f in ((0.022, 0.020), (0.030, 0.0225), (0.090, 0.0232), (0.096, 0.019), (0.096, -0.019), (0.090, -0.0232), (0.030, -0.0225), (0.022, -0.020))], 0.0026, s * 0.0152)
    g.add("body", "polymer_checker", bevel(plate, 0.0016, 3))
    g.add("body", "steel_grey", screw(on_grip(0.059, 0.0, s * 0.0176), (s, 0, 0), 0.0040, 0.0010, "slot"))
# The grip safety standing out of the back strap.
safety = [on_grip(t, -d) for t, d in ((0.004, 0.0278), (0.014, 0.0308), (0.040, 0.0300), (0.062, 0.0272), (0.070, 0.0250))]
g.add("body", "steel_grey", bevel(sweep(smooth_path(safety, 5), flat_section(0.0140, 0.0048)), 0.0014, 2))
# Magazine catch low on the left.
g.add("body", "steel_grey", screw(on_grip(0.091, 0.012, -0.0152), (-1, 0, 0), 0.0055, 0.0026, "plain"))
# The housing above the grip and in front of it, the guard and the trigger.
housing = prism([(-0.078, LOW + 0.002), (-0.074, 0.0060), (-0.066, 0.0015), (0.048, 0.0015), (0.062, 0.0080), (0.064, LOW + 0.002)], 0.0150)
cut(housing, box((0, 0.008, 0.000), (0.0090, 0.030, 0.014)))
g.add("body", "steel", bevel(housing, 0.0010, 2))
bow = sweep([(0, y, z) for y, z in smooth_path([(-0.0185, -0.0100), (-0.0160, -0.0250), (-0.0060, -0.0300), (0.0250, -0.0300), (0.0380, -0.0250), (0.0440, -0.0140), (0.0455, 0.0040)], 6)], flat_section(0.0110, 0.0026))
g.add("body", "steel", bevel(bow, 0.0006, 2))
g.add("trigger", "steel_grey", trigger(0.0, 0.008, -0.0205, 0.0034))
# The selector on the left with its letters, and the frame pins.
slide = prism([(-0.052, 0.0040), (-0.049, 0.0120), (-0.030, 0.0120), (-0.027, 0.0040)], 0.0016, -0.0162)
g.add("body", "steel_grey", bevel(slide, 0.0007, 2))
for i in range(4):
    g.add("body", "dark", box((-0.0179, -0.0465 + i * 0.0047, 0.0080), (0.0004, 0.0016, 0.0064)))
for words, y in (("A", -0.022), ("R", -0.040), ("S", -0.058)):
    g.add("body", "white_paint", text(words, (-0.01510, y, 0.0150), 0.0050, (-1, 0, 0), (0, -1, 0), 0.00005))
for y, z in ((-0.066, 0.0095), (0.034, 0.0095), (0.054, 0.0115)):
    for s in (-1, 1):
        g.add("body", "steel_grey", screw((s * 0.0150, y, z), (s, 0, 0), 0.0025, 0.0009, "plain"))

# ---------------------------------------------------------------- stock, folded under the back
cap = loft([cross(BACK - 0.0060, HALF - 0.0035, LOW + 0.008, TOP - 0.008), cross(BACK - 0.0040, HALF - 0.0006, LOW + 0.002, TOP - 0.002), cross(BACK + 0.0010, HALF + 0.0004, LOW, TOP + 0.0002)])
g.add("body", "steel", bevel(cap, 0.0010, 2, 40))
# The end of the back cap: a pressed boss and its latch, and the rear sling swivel on the left.
g.add("body", "steel", bevel(box((0, BACK - 0.0064, 0.0520), (0.0200, 0.0030, 0.0300)), 0.0013, 3))
g.add("body", "steel_grey", screw((0, BACK - 0.0079, 0.0560), (0, -1, 0), 0.0062, 0.0014, "slot"), screw((0, BACK - 0.0079, 0.0430), (0, -1, 0), 0.0030, 0.0010, "plain"))
g.add("body", "steel_grey", wire([(-0.0184, BACK + 0.012, 0.064), (-0.0256, BACK + 0.012, 0.062), (-0.0272, BACK + 0.012, 0.050), (-0.0250, BACK + 0.012, 0.040), (-0.0180, BACK + 0.012, 0.040)], 0.0014, 8, 5, (0, 1, 0)))
hinge = prism([(BACK - 0.012, 0.0080), (BACK + 0.016, 0.0080), (BACK + 0.016, 0.0210), (BACK - 0.012, 0.0340)], 0.0125)
g.add("body", "steel", bevel(hinge, 0.0012, 2))
g.add("body", "steel_grey", rod((-0.0200, BACK - 0.0030, 0.0150), (0.0200, BACK - 0.0030, 0.0150), 0.0052, n=18))
for s in (-1, 1):
    g.add("body", "steel_grey", screw((s * 0.0200, BACK - 0.0030, 0.0150), (s, 0, 0), 0.0034, 0.0012, "slot"))
    # The two flat arms of the stock, one folded back along the other.
    upper_arm = [(s * 0.0165, BACK - 0.004, 0.0155), (s * 0.0172, -0.110, 0.0070), (s * 0.0172, -0.084, 0.0055)]
    lower_arm = [(s * 0.0142, -0.084, -0.0020), (s * 0.0142, -0.120, -0.0050), (s * 0.0142, -0.168, -0.0075)]
    for path in (upper_arm, lower_arm):
        g.add("body", "steel", bevel(sweep(smooth_path(path, 5), flat_section(0.0036, 0.0090)), 0.0012, 2))
    g.add("body", "steel_grey", screw((s * 0.0188, -0.086, 0.0022), (s, 0, 0), 0.0048, 0.0012, "plain"))
g.add("body", "steel", bevel(box((0, -0.0850, 0.0020), (0.0350, 0.0100, 0.0100)), 0.0026, 2))
butt = prism(smooth_path([(-0.166, 0.0120), (-0.1745, 0.0040), (-0.1750, -0.0240), (-0.1700, -0.0420)], 5) + smooth_path([(-0.1640, -0.0400), (-0.1665, -0.0220), (-0.1660, 0.0000), (-0.1600, 0.0080)], 5), 0.0165)
g.add("body", "steel", bevel(butt, 0.0016, 3))
for i in range(5):
    g.add("body", "steel_grey", bevel(box((0, -0.1750, -0.0030 - i * 0.0062), (0.0280, 0.0016, 0.0022)), 0.0007, 1))

# ---------------------------------------------------------------- bolt (seen in the port) and the cocking knob
g.add("bolt", "bright", bevel(box((0.0085, 0.044, 0.0585), (0.0170, 0.076, 0.0200)), 0.0030, 3))
g.add("bolt", "steel_grey", bevel(box((0.0172, 0.072, 0.0585), (0.0012, 0.0060, 0.0180)), 0.0004, 1))
for z in (0.0545, 0.0625):
    g.add("bolt", "dark", box((0.01725, 0.040, z), (0.0003, 0.044, 0.0012)))
# Knob: ribbed, wide, with the notch that leaves the sight line open.
button = prism([(0.080, TOP + 0.0050), (0.084, TOP + 0.0015), (0.108, TOP + 0.0015), (0.112, TOP + 0.0050), (0.110, TOP + 0.0150), (0.082, TOP + 0.0150)], 0.0150)
cut(button, box((0, 0.096, TOP + 0.0160), (0.0086, 0.060, 0.0150)))
for i in range(5):
    cut(button, *[box((s * 0.0105, 0.0852 + i * 0.0054, TOP + 0.0152), (0.0072, 0.0018, 0.0022)) for s in (-1, 1)])
g.add("handle", "steel_grey", bevel(button, 0.0009, 2))
g.add("handle", "steel_grey", bevel(box((0, 0.096, TOP + 0.0006), (0.0046, 0.0150, 0.0050)), 0.0008, 1))

# ---------------------------------------------------------------- magazine through the grip
MAG = dict(y=-0.0432, z_top=0.0230, length=0.228, lean=-LEAN)
body, plate = magazine(MAG["y"], MAG["z_top"], MAG["length"], depth=0.0172, half=0.0112, lean=MAG["lean"], ribs=((-0.52, -0.10), (0.20, 0.60)), flare=0.0016)
g.add("magazine", "steel", body)
g.add("magazine", "steel_grey", plate)
# Witness holes down the back, and the feed lips with the top round.
for i in range(4):
    y, z = magazine_end(MAG["y"], MAG["z_top"], MAG["length"], lean=MAG["lean"], t=0.150 + i * 0.020)
    g.add("magazine", "dark", rod((-0.0113, y - 0.0085, z), (-0.0109, y - 0.0085, z), 0.0022, n=10))
for s in (-1, 1):
    g.add("magazine", "steel_grey", bevel(box((s * 0.0086, -0.0455, 0.0252), (0.0034, 0.0280, 0.0056), (0, s * -22, 0)), 0.0006, 1))
cartridge(g, "magazine", (0.0, -0.0570, 0.0262), "9mm")
cartridge(g, "round", (0.0, 0.0, 0.0), "9mm")

base_y, base_z = magazine_end(MAG["y"], MAG["z_top"], MAG["length"], lean=MAG["lean"], t=MAG["length"])
grip_at = on_grip(0.048, 0.0)
for name, at in {"sight_rear": (0, REAR_Y, SIGHT), "sight_front": (0, FRONT_Y, SIGHT), "muzzle": (0, MUZZLE, BORE), "port": (0.020, 0.050, 0.063), "handle": (0, 0.096, TOP + 0.015),
                 "grip": grip_at, "guard": (0, 0.122, -0.012), "load_point": (0, base_y, base_z), "trigger_pivot": (0, 0.002, 0.010)}.items():
    g.point(name, at)
g.finish(2048, hold="GUARD", feed="GRIP", chamber="HANDLE_TOP", handle_pull=(0, -0.070, 0), load_way=(0, -math.sin(a), -math.cos(a)),
    bolt_travel=0.060, locks_open=False, eye_relief=0.22, grip_lean=LEAN, guard_half=0.0204, flash=0.75, brass=1)
