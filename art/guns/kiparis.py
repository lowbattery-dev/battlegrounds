"""OTs-02 Kiparis: slim stamped 9x18 submachine gun, stock folded over the top, curved 20-round magazine."""
# Real gun: 590 mm with the stock open, 317 mm folded, barrel 156 mm, 20 rounds, about 1.6 kg.
# Here: receiver from y -0.094 to 0.166, muzzle at 0.224.
import os, sys, math
sys.path.insert(0, os.path.dirname(__file__))
from _smg_b import *

g = Gun("kiparis")
BORE, SIGHT = 0.048, 0.104
HALF = 0.0153
BACK, FRONT, MUZZLE = -0.094, 0.166, 0.224
TOP = 0.070
MAG_Y = 0.058
REAR_Y, FRONT_Y = -0.066, 0.156


# ---------------------------------------------------------------- receiver: a narrow stamping with a rounded cover
body = loft([section(y, w, lo, hi, 4.5) for y, w, lo, hi in (
    (BACK, 0.0136, 0.028, 0.066), (BACK + 0.006, HALF, 0.024, TOP), (0.118, HALF, 0.024, TOP), (0.124, 0.0150, 0.030, TOP), (FRONT - 0.004, 0.0150, 0.030, TOP), (FRONT, 0.0135, 0.032, 0.067))])
cut(body, box((0.015, 0.044, 0.054), (0.012, 0.044, 0.017)), box((-HALF, 0.082, 0.055), (0.005, 0.064, 0.0052)))
g.add("body", "steel", bevel(body, 0.0008, 1))
g.add("body", "dark", box((0, 0.044, 0.049), (0.0215, 0.054, 0.019)))
for s in (-1, 1):
    # Three pressed ribs run down each side of the stamping, and the cover's lip above them.
    g.add("body", "steel", bevel(box((s * (HALF - 0.0001), -0.028, 0.0335), (0.0016, 0.112, 0.0036)), 0.0006, 2))
    g.add("body", "steel", bevel(box((s * (HALF - 0.0002), 0.030, 0.0655), (0.0016, 0.214, 0.0024)), 0.0005, 1))
    nose = prism([(0.086, 0.036), (0.090, 0.032), (0.156, 0.035), (0.160, 0.040), (0.156, 0.046), (0.090, 0.046)], 0.0008, s * HALF)
    g.add("body", "steel", bevel(nose, 0.0006, 2))
    for k in range(4):
        g.add("body", "steel", bevel(box((s * (HALF + 0.0003), -0.088 + 0.0050 * k, 0.050), (0.0014, 0.0022, 0.024)), 0.0005, 1))
for y, z, dy, dz in ((0.044, 0.0638, 0.050, 0.0020), (0.044, 0.0442, 0.050, 0.0020), (0.0208, 0.054, 0.0024, 0.019), (0.0672, 0.054, 0.0024, 0.019)):
    g.add("body", "steel", bevel(box((HALF, y, z), (0.0020, dy, dz)), 0.0005, 2))
g.add("bolt", "bright", bevel(box((0.0098, 0.042, 0.054), (0.0082, 0.052, 0.0150)), 0.0014, 2))
g.add("bolt", "steel_grey", bevel(box((0.0139, 0.052, 0.054), (0.0012, 0.0035, 0.010)), 0.0004, 1))
# The cocking knob rides in the slot on the left and goes back with the bolt.
g.add("handle", "steel_grey", bevel(box((-0.0152, 0.106, 0.055), (0.0050, 0.012, 0.0044)), 0.0006, 2))
g.add("handle", "steel_grey", bevel(knob((-0.0170, 0.106, 0.055), (-0.0285, 0.106, 0.055), 0.0064, 16, 0.0007), 0.0005, 1))
g.add("body", "steel_grey", rod((0, BACK - 0.0045, 0.047), (0, BACK + 0.002, 0.047), 0.0095, n=24), screw((0, BACK - 0.004, 0.047), (0, -1, 0), 0.0050, 0.0012, "slot"))

# ---------------------------------------------------------------- barrel
g.add("body", "steel_grey", bevel(knob((0, FRONT - 0.001, BORE), (0, FRONT + 0.011, BORE), 0.0122, 18, 0.0007), 0.0004, 1))
g.add("body", "steel", bevel(lathe((0, FRONT + 0.009, BORE), (0, MUZZLE, BORE), [(0, 0.0086), (0.030, 0.0086), (0.032, 0.0076), (MUZZLE - FRONT - 0.020, 0.0076), (MUZZLE - FRONT - 0.019, 0.0094), (MUZZLE - FRONT - 0.009, 0.0094), (MUZZLE - FRONT - 0.009, 0.0046), (MUZZLE - FRONT - 0.024, 0.0046)], 28), 0.0005, 1))
g.add("body", "dark", rod((0, MUZZLE - 0.015, BORE), (0, MUZZLE - 0.012, BORE), 0.0047))

# ---------------------------------------------------------------- sights
g.add("body", "steel", bevel(prism([(REAR_Y - 0.014, TOP - 0.002), (REAR_Y + 0.018, TOP - 0.002), (REAR_Y + 0.008, 0.081), (REAR_Y - 0.008, 0.081)], 0.0096), 0.0008, 2))
g.add("body", "steel_grey", *peep(REAR_Y, SIGHT, hole=0.0048, outer=0.0076, thick=0.0030, base=0.080))
for s in (-1, 1):
    ear = prism([(REAR_Y - 0.007, 0.079), (REAR_Y + 0.007, 0.079), (REAR_Y + 0.004, 0.103), (REAR_Y - 0.004, 0.103)], 0.0011, s * 0.0108)
    g.add("body", "steel", bevel(ear, 0.0007, 2))
g.add("body", "steel", bevel(prism([(FRONT_Y - 0.018, TOP - 0.003), (FRONT_Y + 0.008, TOP - 0.003), (FRONT_Y + 0.005, 0.087), (FRONT_Y - 0.006, 0.087)], 0.0060), 0.0009, 2))
g.add("body", "steel", *front_post(FRONT_Y, SIGHT, 0.086, r=0.0011, guard=0.0094, wide=0.0070))

# ---------------------------------------------------------------- stock folded up and forward
for s in (-1, 1):
    g.add("body", "steel_grey", bevel(box((s * 0.0158, BACK + 0.010, 0.061), (0.0058, 0.018, 0.018)), 0.0010, 2))
    g.add("body", "steel_grey", disc(s * 0.0185, BACK + 0.008, 0.062, 0.0056, 0.0024, s), screw((s * 0.0208, BACK + 0.008, 0.062), (s, 0, 0), 0.0030, 0.0006, "slot"))
    arm = [(s * 0.0182, BACK + 0.010, 0.067), (s * 0.0182, BACK + 0.034, 0.0760), (s * 0.0182, 0.060, 0.0762), (s * 0.0190, 0.150, 0.0762), (s * 0.0205, 0.178, 0.0745)]
    g.add("body", "paint_black", tube(arm, 0.0034, n=10, steps=4))
# The butt plate rests over the muzzle end, under the front sight.
plate = prism([(0.172, 0.0790), (0.182, 0.0795), (0.189, 0.070), (0.186, 0.052), (0.177, 0.050), (0.176, 0.066)], 0.0240)
cut(plate, box((0, 0.182, 0.048), (0.024, 0.040, 0.0300)))
g.add("body", "paint_black", bevel(plate, 0.0022, 2))
for s in (-1, 1):
    for k in range(3):
        g.add("body", "rubber", bevel(box((s * 0.0182, 0.1885 - 0.0006 * k, 0.055 + 0.0055 * k), (0.0095, 0.0028, 0.0030)), 0.0008, 1))

# ---------------------------------------------------------------- trigger housing, magazine well, grip
lower = prism([(-0.076, 0.026), (-0.068, 0.009), (-0.052, 0.005), (0.026, 0.006), (MAG_Y - 0.020, 0.004), (MAG_Y - 0.019, -0.012), (MAG_Y + 0.022, -0.012), (MAG_Y + 0.030, 0.008), (0.104, 0.016), (0.110, 0.026)], 0.0142)
cut(lower, box((0, MAG_Y, -0.01), (0.0242, 0.0305, 0.060)))
g.add("body", "steel", bevel(lower, 0.0012, 2))
g.add("body", "steel", bevel(loft([section(y, 0.0158, -0.0150, -0.0085, 9) for y in (MAG_Y - 0.0210, MAG_Y + 0.0235)]), 0.0010, 2))
g.add("body", "steel", trigger_guard(-0.028, MAG_Y - 0.020, 0.008, drop=0.034, width=0.0100, thick=0.0026))
g.add("body", "steel_grey", bevel(prism([(MAG_Y + 0.0235, 0.004), (MAG_Y + 0.031, 0.006), (MAG_Y + 0.030, -0.018), (MAG_Y + 0.0245, -0.022), (MAG_Y + 0.0245, -0.010)], 0.0048), 0.0008, 2))
g.add("body", "polymer", grip((-0.034, 0.012), lean=15, length=0.090, width=0.0142, depth=0.0188, swell=1.07, power=2.8))
for s in (-1, 1):
    # Ribbed panels on the grip.
    for k in range(9):
        z = -0.008 - 0.0064 * k
        y = -0.034 - math.tan(math.radians(15)) * (0.012 - z)
        g.add("body", "rubber", bevel(box((s * 0.0139, y, z), (0.0026, 0.0230, 0.0030)), 0.0009, 1))
    g.add("body", "steel_grey", screw((s * 0.0158, -0.050, -0.037), (s, 0, 0), 0.0040, 0.0008, "slot"))
g.add("trigger", "steel_grey", trigger(top=0.013, bottom=-0.016, half=0.0030))

# Selector over the grip with its marks.
for s in (-1, 1):
    g.add("body", "steel_grey", disc(s * (HALF - 0.001), -0.028, 0.036, 0.0062, 0.0030, s))
    lever = prism([(-0.032, 0.0390), (-0.027, 0.0415), (-0.003, 0.0340), (-0.003, 0.0295), (-0.009, 0.0288), (-0.030, 0.0322)], 0.0012, s * (HALF + 0.0028))
    g.add("body", "steel_grey", bevel(lever, 0.0007, 2))
    g.add("body", "white_paint", marks("ПР", s * (HALF + 0.0001), -0.048, 0.041, 0.0040))
    g.add("body", "red_paint", marks("АВ", s * (HALF + 0.0001), 0.004, 0.042, 0.0040))
g.add("body", "dark", marks("ОЦ-02  9x18  KP 0952", -HALF - 0.00005, -0.038, 0.050, 0.0048))
g.add("body", "steel_grey", *pins([(-0.064, 0.016), (-0.008, 0.015), (0.030, 0.016), (0.088, 0.024), (0.136, 0.053)], HALF - 0.0012, 0.0026, 0.0010))
g.add("body", "steel_grey", sling_loop((-HALF + 0.001, -0.080, 0.036), wide=0.016, tall=0.008, side=True))
g.add("body", "steel_grey", sling_loop((-HALF + 0.001, 0.142, 0.055), wide=0.015, tall=0.008, side=True))

# ---------------------------------------------------------------- magazine: 20 rounds in a gentle curve
mag, plate = magazine(MAG_Y, 0.028, 0.152, depth=0.0147, half=0.0115, curve=0.42, ribs=((-0.56, -0.14), (0.14, 0.56)))
g.add("magazine", "steel", mag)
g.add("magazine", "steel_grey", plate)
cartridge(g, "magazine", (0.0014, MAG_Y - 0.0125, 0.0300), "9x18")
cartridge(g, "round", (0, 0, 0), "9x18")
load = magazine_end(MAG_Y, 0.028, 0.152, curve=0.42, t=0.098)

for name, at in {"sight_rear": (0, REAR_Y, SIGHT), "sight_front": (0, FRONT_Y, SIGHT), "muzzle": (0, MUZZLE, BORE), "port": (0.017, 0.044, 0.055),
                 "handle": (-0.028, 0.106, 0.056), "grip": (0, -0.045, -0.030), "guard": (0, 0.070, -0.036), "load_point": (0, load[0], load[1]),
                 "trigger_pivot": (0, 0.002, 0.013)}.items():
    g.point(name, at)
g.finish(2048, hold="MAGAZINE", feed="BOX", chamber="HANDLE_LEFT", handle_pull=(0, -0.052, 0), load_way=(0, 0, -1), load_rock=8,
    bolt_travel=0.034, locks_open=False, eye_relief=0.21, grip_lean=15, guard_half=0.0125, flash=0.55, brass=1,
    hold_offset=(0, load[0] - 0.090, load[1] + 0.100))
