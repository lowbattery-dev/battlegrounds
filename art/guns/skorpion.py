"""Skorpion vz. 61: pocket machine pistol in .32, wire stock folded over the top, wooden grip. 0.27 m."""
import os, sys, math
sys.path.insert(0, os.path.dirname(__file__))
from parts import *

# Real measurements: 270 mm with the stock folded, 115 mm barrel, 43 mm over the cocking knobs,
# sight radius 171 mm, curved 20-round magazine ahead of the trigger.
g = Gun("skorpion")
BORE = 0.036
SIGHT = 0.0715
REAR_Y, FRONT_Y = -0.058, 0.113
BACK, NOSE = -0.080, 0.140       # ends of the receiver
MUZZLE = 0.188
HALF = 0.0152                    # half width of the upper receiver


def wire(points, r, n=10, steps=5, up=(1, 0, 0)):
    return sweep(smooth_path(points, steps), round_section(r, n), up=up)


# ---------------------------------------------------------------- upper receiver: flat sides, rounded back
def shell_ring(y, w=HALF, top=0.0580, bottom=0.0195):
    """Flat sides below, a soft arch above."""
    mid = 0.043
    ring = [(w, y, bottom)]
    for i in range(17):
        a = math.pi * i / 16
        ring.append((w * math.copysign(abs(math.cos(a)) ** 0.55, math.cos(a)), y, mid + (top - mid) * abs(math.sin(a)) ** 0.62))
    ring.append((-w, y, bottom))
    return ring

upper = loft([shell_ring(BACK, 0.0138, 0.0545), shell_ring(BACK + 0.0035), shell_ring(NOSE - 0.002), shell_ring(NOSE, 0.0142, 0.0568)])
port = box((0, 0.030, 0.060), (0.0150, 0.050, 0.020))
slots = [bevel(box((s * HALF, 0.033, 0.0385), (0.0040, 0.070, 0.0064)), 0.0019, 3) for s in (-1, 1)]
flats = [bevel(box((s * (HALF + 0.0012), 0.098, 0.0300), (0.0040, 0.040, 0.0090)), 0.0035, 3) for s in (-1, 1)]
cut(upper, port, *slots, *flats)
g.add("body", "steel", bevel(upper, 0.0007, 2))
g.add("body", "dark", box((0, 0.033, 0.040), (HALF * 2 - 0.0036, 0.078, 0.022)))
# Raised frame round the ejection port.
for s in (-1, 1):
    g.add("body", "steel", bevel(box((s * 0.0086, 0.030, 0.0578), (0.0022, 0.054, 0.0018)), 0.0006, 2))
for y in (0.0035, 0.0565):
    g.add("body", "steel", bevel(box((0, y, 0.0578), (0.0194, 0.0024, 0.0018)), 0.0006, 2))
# Cross pins holding barrel and back plate, and the takedown pin.
for y, z, r in ((0.106, 0.047, 0.0030), (0.118, 0.027, 0.0024), (-0.068, 0.046, 0.0028), (-0.026, 0.026, 0.0022)):
    for s in (-1, 1):
        g.add("body", "steel_grey", screw((s * HALF, y, z), (s, 0, 0), r, 0.0008, "plain"))
g.add("body", "dark", text("vz 61   72 4418", (-HALF - 0.00005, -0.022, 0.0485), 0.0048, (-1, 0, 0), (0, -1, 0), 0.00005))

# The back plate: a pressed panel, the buffer rivet and the two tongues that hold it.
g.add("body", "steel", bevel(box((0, BACK - 0.0008, 0.0385), (0.0196, 0.0026, 0.0250)), 0.0011, 2))
g.add("body", "steel_grey", screw((0, BACK - 0.0020, 0.0395), (0, -1, 0), 0.0050, 0.0012, "plain"), screw((0, BACK - 0.0020, 0.0295), (0, -1, 0), 0.0022, 0.0008, "slot"))
for i in range(3):
    g.add("body", "dark", box((0, BACK - 0.0022, 0.0462 + i * 0.0022), (0.0130, 0.0004, 0.0008)))

# ---------------------------------------------------------------- lower frame with the magazine housing and trigger guard
frame = prism([(-0.077, 0.0200), (-0.077, 0.0060), (-0.064, -0.0010), (0.0300, -0.0010), (0.0320, -0.0290), (0.0345, -0.0320), (0.0760, -0.0300),
               (0.0790, -0.0260), (0.0800, -0.0010), (0.1240, 0.0040), (0.1380, 0.0125), (0.1380, 0.0200)], 0.0128)
cut(frame, box((0, 0.0558, -0.02), (0.0192, 0.0300, 0.060)))
# The slot the trigger hangs in, and the hollow panels on the housing.
cut(frame, box((0, 0.004, 0.000), (0.0080, 0.022, 0.016)))
cut(frame, *[bevel(box((s * 0.0132, 0.056, -0.013), (0.0030, 0.032, 0.020)), 0.0013, 2) for s in (-1, 1)])
g.add("body", "steel", bevel(frame, 0.0008, 2))
g.add("body", "dark", box((0, 0.0558, 0.008), (0.0180, 0.0290, 0.010)))
g.add("body", "steel", bevel(box((0, 0.0240, 0.0198), (HALF * 2 + 0.0006, 0.190, 0.0016)), 0.0005, 1))
bow = sweep([(0, y, z) for y, z in smooth_path([(-0.0210, 0.0010), (-0.0205, -0.0120), (-0.0150, -0.0250), (-0.0030, -0.0285), (0.0180, -0.0285), (0.0290, -0.0270), (0.0335, -0.0220)], 6)],
            flat_section(0.0100, 0.0024))
g.add("body", "steel", bevel(bow, 0.0005, 2))
g.add("trigger", "steel_grey", trigger(0.0, 0.006, -0.0200, 0.0030))
# Selector on the left with its three marks, the hammer pins and the magazine catch.
for y, z in ((-0.004, 0.0100), (-0.030, 0.0100), (0.022, 0.0110), (0.100, 0.0110)):
    for s in (-1, 1):
        g.add("body", "steel_grey", screw((s * 0.0128, y, z), (s, 0, 0), 0.0022, 0.0009, "plain"))
g.add("body", "steel_grey", screw((-0.0128, -0.046, 0.0085), (-1, 0, 0), 0.0050, 0.0022, "slot"))
lever = prism([(-0.049, 0.0050), (-0.046, 0.0125), (-0.028, 0.0108), (-0.0255, 0.0085), (-0.028, 0.0062), (-0.045, 0.0040)], 0.0010, -0.0152)
g.add("body", "steel_grey", bevel(lever, 0.0005, 2))
for words, y, z in (("20", -0.062, 0.0130), ("1", -0.046, 0.0166), ("0", -0.031, 0.0158)):
    g.add("body", "white_paint", text(words, (-0.01290, y, z), 0.0046, (-1, 0, 0), (0, -1, 0), 0.00005))
g.add("body", "steel_grey", bevel(box((-0.0140, 0.0310, -0.0140), (0.0036, 0.0080, 0.0110)), 0.0012, 2))
g.add("body", "dark", box((-0.0159, 0.0310, -0.0140), (0.0005, 0.0060, 0.0016)))

# ---------------------------------------------------------------- wooden grip on a steel frame
LEAN = 13.0
stick = grip((-0.0480, 0.0030), lean=LEAN, length=0.086, width=0.0148, depth=0.0205, swell=1.08, power=2.8, cap=False)
g.add("body", "wood_grip", stick)
a = math.radians(LEAN)
down, ahead = Vector((0, -math.sin(a), -math.cos(a))), Vector((0, math.cos(a), -math.sin(a)))
top = Vector((0, -0.0480, 0.0030))
def on_grip(t, f=0.0, x=0.0):
    p = top + down * t + ahead * f
    return (x, p.y, p.z)
# The back strap, the butt cap and its lanyard ring.
back = [on_grip(t, -d) for t, d in ((-0.004, 0.0215), (0.012, 0.0208), (0.040, 0.0182), (0.066, 0.0196), (0.086, 0.0232))]
g.add("body", "steel", bevel(sweep(smooth_path(back, 5), flat_section(0.0120, 0.0032)), 0.0008, 2))
cap = loft([[(p[0], p[1], p[2]) for p in [on_grip(t, d * math.sin(math.tau * i / 24), w * math.cos(math.tau * i / 24)) for i in range(24)]]
            for t, w, d in ((0.0845, 0.0150, 0.0232), (0.0905, 0.0150, 0.0232), (0.0920, 0.0132, 0.0214))])
g.add("body", "steel", bevel(cap, 0.0006, 2))
g.add("body", "steel_grey", wire([on_grip(0.0900, -0.012), on_grip(0.1010, -0.015), on_grip(0.1030, -0.024), on_grip(0.0960, -0.028), on_grip(0.0880, -0.022)], 0.0013, 8, 5))
for t in (0.022, 0.066):
    for s in (-1, 1):
        g.add("body", "steel_grey", screw(on_grip(t, 0.0, s * 0.0149), (s, 0, 0), 0.0032, 0.0010, "slot"))

# ---------------------------------------------------------------- barrel and muzzle
g.add("body", "steel", lathe((0, NOSE - 0.003, BORE), (0, MUZZLE, BORE), [(0, 0.0118), (0.0090, 0.0118), (0.0105, 0.0078), (0.043, 0.0072), (0.0435, 0.0088), (MUZZLE - NOSE + 0.002, 0.0088), (MUZZLE - NOSE + 0.003, 0.0078), (MUZZLE - NOSE + 0.003, 0.0042), (0.046, 0.0042)], 28))
g.add("body", "steel_grey", knob((0, 0.1720, BORE), (0, 0.1825, BORE), 0.0093, 20, 0.0007))
g.add("body", "dark", rod((0, 0.172, BORE), (0, MUZZLE - 0.001, BORE), 0.0040, n=16))

# ---------------------------------------------------------------- sights
# Rear: a flip blade between two cheeks at the very back.
g.add("body", "steel", bevel(prism([(REAR_Y - 0.012, 0.0560), (REAR_Y + 0.014, 0.0560), (REAR_Y + 0.011, 0.0615), (REAR_Y - 0.009, 0.0615)], 0.0090), 0.0008, 2))
for s in (-1, 1):
    g.add("body", "steel", bevel(prism([(REAR_Y - 0.0070, 0.060), (REAR_Y + 0.0070, 0.060), (REAR_Y + 0.0040, 0.0665), (REAR_Y - 0.0040, 0.0665)], 0.0011, s * 0.0080), 0.0004, 2))
blade = box((0, REAR_Y, SIGHT - 0.0058), (0.0130, 0.0028, 0.0116))
cut(blade, bevel(box((0, REAR_Y, SIGHT + 0.0006), (0.0052, 0.01, 0.0088)), 0.0013, 3))
g.add("body", "steel", bevel(blade, 0.0004, 2))
g.add("body", "steel_grey", rod((-0.0095, REAR_Y, 0.0618), (0.0095, REAR_Y, 0.0618), 0.0018, n=12))
g.add("body", "white_paint", text("150", (0, REAR_Y - 0.0090, 0.0617), 0.0030, (0, 0, 1), (1, 0, 0), 0.00004))
# Front: a post between two ears.
g.add("body", "steel", bevel(prism([(FRONT_Y - 0.011, 0.0560), (FRONT_Y + 0.012, 0.0560), (FRONT_Y + 0.008, 0.0618), (FRONT_Y - 0.007, 0.0618)], 0.0088), 0.0009, 2))
for s in (-1, 1):
    ear = sweep(smooth_path([(s * 0.0072, FRONT_Y, 0.0600), (s * 0.0088, FRONT_Y, 0.0670), (s * 0.0086, FRONT_Y, 0.0720), (s * 0.0066, FRONT_Y, 0.0768)], 5), flat_section(0.0085, 0.0022), up=(0, 1, 0))
    g.add("body", "steel", bevel(ear, 0.0005, 2))
g.add("body", "steel_grey", rod((0, FRONT_Y, 0.0600), (0, FRONT_Y, 0.0645), 0.0030, n=14), rod((0, FRONT_Y, 0.0630), (0, FRONT_Y, SIGHT), 0.0015, 0.0012, n=14))

# ---------------------------------------------------------------- wire stock, folded over the top
for s in (-1, 1):
    x = s * 0.0196
    arm = [(x, -0.0700, 0.0240), (x, -0.0705, 0.0400), (x, -0.0620, 0.0510), (x, -0.0400, 0.0540), (x, 0.0500, 0.0545), (x, 0.1500, 0.0550), (x, 0.1830, 0.0545)]
    g.add("body", "steel", wire(arm, 0.0030, 10, 5))
    g.add("body", "steel", bevel(rod((s * 0.0135, -0.0700, 0.0240), (s * 0.0235, -0.0700, 0.0240), 0.0056, n=18), 0.0007, 1))
    g.add("body", "steel_grey", screw((s * 0.0235, -0.0700, 0.0240), (s, 0, 0), 0.0032, 0.0012, "slot"))
    # The clips on the receiver that the folded arms rest in.
    g.add("body", "steel", bevel(box((s * 0.0170, 0.1180, 0.0520), (0.0036, 0.0100, 0.0060)), 0.0008, 1))
# The butt plate: a curved pressing that lies across the nose, above the muzzle.
butt = prism([(0.1780, 0.0480), (0.1840, 0.0450), (0.1915, 0.0470), (0.1915, 0.0565), (0.1850, 0.0600), (0.1780, 0.0590)], 0.0235)
cut(butt, bevel(box((0, 0.1845, 0.0460), (0.020, 0.030, 0.012)), 0.0045, 3))
g.add("body", "steel", bevel(butt, 0.0016, 3))
for i in range(3):
    g.add("body", "steel_grey", bevel(box((0, 0.1918, 0.0497 + i * 0.0030), (0.040, 0.0010, 0.0013)), 0.0004, 1))

# ---------------------------------------------------------------- bolt with the two round cocking knobs
g.add("bolt", "bright", bevel(box((0, 0.0340, 0.0468), (0.0170, 0.0600, 0.0170)), 0.0030, 3))
g.add("bolt", "steel_grey", bevel(box((0, 0.0560, 0.0553), (0.0060, 0.0100, 0.0018)), 0.0005, 1))
g.add("bolt", "bright", bevel(box((0.0050, 0.0180, 0.0553), (0.0036, 0.0180, 0.0016)), 0.0005, 1))
for s in (-1, 1):
    g.add("bolt", "steel_grey", rod((s * 0.0080, 0.0640, 0.0385), (s * 0.0190, 0.0640, 0.0385), 0.0028, n=12))
    g.add("bolt", "bright", knob((s * 0.0180, 0.0640, 0.0385), (s * 0.0262, 0.0640, 0.0385), 0.0076, 16, 0.0008))
    g.add("bolt", "steel_grey", screw((s * 0.0262, 0.0640, 0.0385), (s, 0, 0), 0.0048, 0.0008, "plain"))

# ---------------------------------------------------------------- magazine
MAG = dict(y=0.0558, z_top=0.004, length=0.150, curve=0.230)
body, plate = magazine(MAG["y"], MAG["z_top"], MAG["length"], depth=0.0138, half=0.0090, curve=MAG["curve"], ribs=((-0.56, -0.16), (0.16, 0.56)), flare=0.0014)
g.add("magazine", "steel", body)
g.add("magazine", "steel_grey", plate)
for s in (-1, 1):
    g.add("magazine", "steel_grey", bevel(box((s * 0.0070, 0.0545, 0.0060), (0.0030, 0.0240, 0.0048), (0, s * -22, 0)), 0.0006, 1))
cartridge(g, "magazine", (0.0, 0.0445, 0.0062), ".32")
cartridge(g, "round", (0.0, 0.0, 0.0), ".32")

load_y, load_z = magazine_end(MAG["y"], MAG["z_top"], MAG["length"], curve=MAG["curve"])
for name, at in {"sight_rear": (0, REAR_Y, SIGHT), "sight_front": (0, FRONT_Y, SIGHT), "muzzle": (0, MUZZLE, BORE), "port": (0, 0.035, 0.060), "handle": (-0.028, 0.064, 0.0385),
                 "grip": (0, -0.0545, -0.033), "guard": (0, 0.055, -0.031), "load_point": (0, load_y, load_z), "trigger_pivot": (0, 0.002, 0.008)}.items():
    g.point(name, at)
g.finish(1024, hold="PISTOL", feed="BOX", chamber="HANDLE_LEFT", handle_pull=(0, -0.052, 0), load_rock=0, load_way=(0, 0.08, -1),
    bolt_travel=0.048, locks_open=True, eye_relief=0.25, grip_lean=LEAN, guard_half=0.0128, flash=0.6, brass=1)
