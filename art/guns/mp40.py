"""MP40: 9 mm submachine gun. Tube receiver, bakelite frame, 32-round magazine, stock folding under. 0.83 m."""
import os, sys, math
sys.path.insert(0, os.path.dirname(__file__))
from parts import *

# Real sizes (metres): 0.833 long with the stock out, 0.630 folded, barrel 0.251, receiver tube 34 mm,
# magazine about 33 x 22 mm in section. Muzzle at y 0.430, butt at y -0.403, sight radius 0.41.
g = Gun("mp40")
# Real bakelite on this gun is a dark chocolate brown, not the orange-red of an AK magazine.
SURFACES["bakelite_brown"] = dict(SURFACES["bakelite"], base=(0.070, 0.028, 0.016), worn=(0.13, 0.058, 0.030), rough=(0.26, 0.46))
SURFACES["bakelite_brown_ribs"] = dict(SURFACES["bakelite_brown"], pattern="ribs", pitch=0.0050)

BORE = 0.050
SIGHT = 0.104
TUBE = 0.0172                    # radius of the receiver tube
BACK, NOSE = -0.176, 0.208       # its ends
MUZZLE = 0.430
REAR_Y, FRONT_Y = -0.012, 0.398
MAG_Y, MAG_TOP, MAG_LONG = 0.136, 0.030, 0.246
MOUTH = -0.040                   # bottom of the magazine housing
KNOB_Y = 0.058                   # the cocking handle, forward
BROWN = "bakelite_brown"


def soft(obj, width=0.0007, segments=1, angle=32):
    return bevel(obj, width, segments, angle)


def tube_on(y0, y1, r, n=36):
    return lathe((0, y0, BORE), (0, y1, BORE), [(0, r), (y1 - y0, r)], n)


def wire(points, r, n=10, steps=5, up=(1, 0, 0)):
    return sweep(smooth_path(points, steps), round_section(r, n), up=up)


# ---------------------------------------------------------------- receiver tube: handle slot, safety notch, port
tube = lathe((0, BACK, BORE), (0, NOSE, BORE), [(0, TUBE - 0.0008), (0.0010, TUBE), (NOSE - BACK - 0.0010, TUBE), (NOSE - BACK, TUBE - 0.0008)], 40)
slot = box((-0.016, 0.008, BORE), (0.016, 0.116, 0.0074))
notch_up = box((-0.014, -0.046, BORE + 0.0070), (0.016, 0.0085, 0.0100))
port = bevel(box((0.017, 0.130, BORE + 0.0015), (0.016, 0.074, 0.0200)), 0.0045, 2)
cut(tube, slot, notch_up, port)
g.add("body", "steel", soft(tube, 0.0006))
g.add("body", "dark", box((-0.0086, 0.004, BORE + 0.002), (0.0006, 0.130, 0.018)), box((0.0088, 0.130, BORE + 0.0015), (0.0006, 0.076, 0.021)))
# Raised bands where the frame, the magazine housing and the barrel nut are fitted.
for y0, y1 in ((-0.170, -0.156), (0.106, 0.1125), (0.1605, 0.170), (0.196, 0.206)):
    band = tube_on(y0, y1, TUBE + 0.0009, 40)
    cut(band, box((0.017, 0.130, BORE + 0.0015), (0.016, 0.074, 0.0200)))
    g.add("body", "steel", soft(band, 0.0005))
# Cross pins and the two vent holes.
for y, z in ((-0.150, 0.056), (0.186, 0.050)):
    for s in (-1, 1):
        g.add("body", "steel_grey", screw((s * (TUBE - 0.0004), y, z), (s, 0, 0), 0.0030, 0.0008, "plain"))
for y in (0.178, 0.190):
    g.add("body", "dark", rod((0.0160, y, BORE + 0.0072), (0.01625, y, BORE + 0.0072), 0.0020, n=10))
g.add("body", "white_paint", text("BG 4721", (-TUBE - 0.00005, -0.100, BORE), 0.0060, (-1, 0, 0), (0, -1, 0), 0.00005))
# End cap with a knurled rim and its button.
g.add("body", "steel", knob((0, BACK - 0.0110, BORE), (0, BACK + 0.001, BORE), 0.0180, 24, 0.0009))
g.add("body", "steel_grey", lathe((0, BACK - 0.0170, BORE), (0, BACK - 0.010, BORE), [(0, 0.0052), (0.002, 0.0070), (0.007, 0.0070)], 20))

# ---------------------------------------------------------------- bolt in the port, and the cocking handle on the left
bolt = lathe((0, 0.060, BORE), (0, 0.194, BORE), [(0, 0.0134), (0.064, 0.0134), (0.066, 0.0118), (0.074, 0.0118), (0.076, 0.0134), (0.134, 0.0134)], 28)
g.add("bolt", "bright", soft(bolt, 0.0004))
g.add("bolt", "steel_grey", soft(box((0.0132, 0.150, BORE + 0.0035), (0.0016, 0.026, 0.0042)), 0.0005))
g.add("bolt", "steel_grey", soft(lathe((-0.012, KNOB_Y, BORE), (-0.0300, KNOB_Y, BORE), [(0, 0.0036), (0.018, 0.0036)], 16), 0.0004))
g.add("bolt", "steel", soft(knob((-0.0250, KNOB_Y, BORE), (-0.0430, KNOB_Y, BORE), 0.0072, 14, 0.0008), 0.0005))
g.add("bolt", "steel_grey", screw((-0.0428, KNOB_Y, BORE), (-1, 0, 0), 0.0046, 0.0012, "plain"))

# ---------------------------------------------------------------- barrel nut, barrel, muzzle
g.add("body", "steel_grey", knob((0, NOSE - 0.001, BORE), (0, NOSE + 0.024, BORE), 0.0190, 12, 0.0022))
g.add("body", "steel", lathe((0, NOSE + 0.022, BORE), (0, NOSE + 0.036, BORE), [(0, 0.0150), (0.007, 0.0150), (0.009, 0.0118), (0.014, 0.0110)], 28))
g.add("body", "steel", lathe((0, NOSE + 0.034, BORE), (0, MUZZLE - 0.014, BORE), [(0, 0.0098), (0.030, 0.0092), (0.032, 0.0084), (MUZZLE - 0.014 - NOSE - 0.034, 0.0082)], 24))
g.add("body", "steel_grey", knob((0, MUZZLE - 0.016, BORE), (0, MUZZLE - 0.002, BORE), 0.0106, 20, 0.0006))
g.add("body", "steel", pipe((0, MUZZLE - 0.004, BORE), (0, MUZZLE, BORE), 0.0092, 0.0047, depth=0.003))
g.add("body", "dark", rod((0, MUZZLE - 0.0028, BORE), (0, MUZZLE - 0.0020, BORE), 0.0048, n=16))
# The resting bar under the barrel, with its hook, clamped at both ends.
bar = prism([(0.230, 0.0420), (0.366, 0.0420), (0.366, 0.0340), (0.378, 0.0240), (0.370, 0.0205), (0.352, 0.0320), (0.240, 0.0320), (0.230, 0.0360)], 0.0050)
g.add("body", "bakelite_brown", soft(bar, 0.0016, 2))
for y in (0.248, 0.350):
    g.add("body", "steel", soft(box((0, y, 0.0415), (0.0124, 0.011, 0.0150)), 0.0016))
    for s in (-1, 1):
        g.add("body", "steel_grey", screw((s * 0.0062, y, 0.0375), (s, 0, 0), 0.0026, 0.0007, "slot"))

# ---------------------------------------------------------------- front sight: ramp, post and hood
g.add("body", "steel", soft(lathe((0, FRONT_Y - 0.012, BORE), (0, FRONT_Y + 0.012, BORE), [(0, 0.0100), (0.002, 0.0116), (0.022, 0.0116), (0.024, 0.0100)], 28), 0.0004))
ramp = prism([(FRONT_Y - 0.026, 0.0570), (FRONT_Y + 0.012, 0.0570), (FRONT_Y + 0.010, 0.0930), (FRONT_Y - 0.006, 0.0930)], 0.0048)
g.add("body", "steel", soft(ramp, 0.0012))
g.add("body", "steel_grey", soft(box((0, FRONT_Y + 0.001, 0.0928), (0.0120, 0.012, 0.0036)), 0.0007))
g.add("body", "steel_grey", rod((0, FRONT_Y + 0.001, 0.093), (0, FRONT_Y + 0.001, SIGHT), 0.0019, 0.0015, n=14))
g.add("body", "steel", soft(ears((0, FRONT_Y + 0.001, SIGHT - 0.0010), 0.0118, 0.0022, 0.016, -62, 242, 30), 0.0005))

# ---------------------------------------------------------------- rear sight: a base on the tube, two leaves
base = prism([(REAR_Y - 0.022, 0.0640), (REAR_Y + 0.030, 0.0640), (REAR_Y + 0.026, 0.0745), (REAR_Y + 0.012, 0.0850), (REAR_Y - 0.016, 0.0850), (REAR_Y - 0.022, 0.0760)], 0.0098)
g.add("body", "steel", soft(base, 0.001))
for s in (-1, 1):
    cheek = prism([(REAR_Y - 0.012, 0.0820), (REAR_Y + 0.014, 0.0820), (REAR_Y + 0.008, 0.0945), (REAR_Y - 0.006, 0.0945)], 0.0013, s * 0.0102)
    g.add("body", "steel", soft(cheek, 0.0008))
    g.add("body", "steel_grey", screw((s * 0.0098, REAR_Y + 0.019, 0.0705), (s, 0, 0), 0.0028, 0.0007, "slot"))
g.add("body", "steel_grey", notch(REAR_Y, SIGHT, half=0.0072, gap=0.0070, deep=0.0070, height=SIGHT - 0.0835, thick=0.0030))
g.add("body", "steel_grey", soft(box((0, REAR_Y + 0.0150, 0.0862), (0.0130, 0.0200, 0.0024)), 0.0006))
g.add("body", "steel_grey", rod((-0.0100, REAR_Y + 0.0050, 0.0858), (0.0100, REAR_Y + 0.0050, 0.0858), 0.0022, n=12))
g.add("body", "white_paint", text("100", (0, REAR_Y - 0.0016, SIGHT - 0.0125), 0.0040, (0, -1, 0), (1, 0, 0), 0.00005))

# ---------------------------------------------------------------- bakelite frame under the tube
frame = prism([(-0.152, 0.0400), (0.108, 0.0400), (0.108, 0.0180), (0.096, 0.0120), (0.066, 0.0090), (0.046, 0.0010), (-0.028, -0.0010),
               (-0.078, -0.0020), (-0.092, 0.0060), (-0.140, 0.0120), (-0.152, 0.0210)], 0.0168)
g.add("body", BROWN, soft(frame, 0.0046, 3, 40))
for s in (-1, 1):
    # A raised flat along each side, its screws and the steel strip where it meets the tube.
    g.add("body", BROWN, soft(prism([(-0.138, 0.0300), (0.098, 0.0300), (0.090, 0.0190), (0.040, 0.0110), (-0.076, 0.0100), (-0.138, 0.0200)], 0.0007, s * 0.0170), 0.0006))
    for y, z in ((-0.128, 0.0240), (-0.064, 0.0090), (0.052, 0.0170), (0.090, 0.0230)):
        g.add("body", "steel_grey", screw((s * 0.0176, y, z), (s, 0, 0), 0.0034 if y < 0.08 else 0.0028, 0.0008, "slot" if s < 0 else "plain"))
    g.add("body", "steel", soft(box((s * 0.0158, -0.022, 0.0385), (0.0030, 0.256, 0.0042)), 0.0008))
# The take-down plunger in front of the guard.
g.add("body", "steel_grey", knob((0, 0.064, 0.0100), (0, 0.064, -0.0030), 0.0072, 16, 0.0007))
g.add("body", "steel", rod((0, 0.064, -0.0028), (0, 0.064, -0.0050), 0.0048, n=16))

# ---------------------------------------------------------------- pistol grip: bakelite slabs on a steel frame
LEAN = math.radians(16)
DOWN, AHEAD = Vector((0, -math.sin(LEAN), -math.cos(LEAN))), Vector((0, math.cos(LEAN), -math.sin(LEAN)))
HEAD = Vector((0, -0.047, 0.006))
LONG = 0.096


def on_grip(t, f, x=0.0):
    p = HEAD + DOWN * t + AHEAD * f
    return (x, p.y, p.z)


def slice_at(t, half, front, back, power=3.0):
    c = HEAD + DOWN * t + AHEAD * ((front - back) / 2)
    d = (front + back) / 2
    ring = []
    for i in range(28):
        q = math.tau * i / 28
        cc, ss = math.cos(q), math.sin(q)
        ring.append(tuple(c + Vector((half * math.copysign(abs(cc) ** (2 / power), cc), 0, 0)) + AHEAD * (d * math.copysign(abs(ss) ** (2 / power), ss))))
    return ring


core = loft([slice_at(-0.006, 0.0124, 0.0215, 0.0225), slice_at(0.022, 0.0118, 0.0190, 0.0200), slice_at(LONG, 0.0122, 0.0215, 0.0215)])
g.add("body", "steel", soft(core, 0.0012, 2, 40))
for s in (-1, 1):
    outline = ((0.010, 0.0150), (0.022, 0.0170), (0.086, 0.0185), (0.091, 0.0140), (0.091, -0.0140), (0.086, -0.0185), (0.022, -0.0170), (0.010, -0.0140))
    slab = prism([(on_grip(t, f)[1], on_grip(t, f)[2]) for t, f in outline], 0.0030, s * 0.0130)
    g.add("body", "bakelite_brown_ribs", soft(slab, 0.0022, 2, 40))
    g.add("body", "steel_grey", screw(on_grip(0.052, 0.0, s * 0.0158), (s, 0, 0), 0.0046, 0.0010, "slot"))
foot = loft([slice_at(LONG - 0.001, 0.0134, 0.0228, 0.0228), slice_at(LONG + 0.0065, 0.0134, 0.0228, 0.0228), slice_at(LONG + 0.0090, 0.0112, 0.0200, 0.0200)])
g.add("body", "steel", soft(foot, 0.0008))
grip_at = on_grip(0.046, 0.0)
# Guard and trigger.
bow = [(0, y, z) for y, z in smooth_path([(-0.031, -0.0010), (-0.030, -0.0200), (-0.018, -0.0300), (0.014, -0.0305), (0.034, -0.0240), (0.040, -0.0100), (0.043, 0.0040)], 6)]
g.add("body", "steel", soft(sweep(bow, flat_section(0.0100, 0.0028)), 0.0007))
g.add("trigger", "steel_grey", trigger(0.0, 0.008, -0.0205, 0.0034))

# ---------------------------------------------------------------- magazine housing: ribbed, with the catch on the left
house = prism([(0.1110, 0.0420), (0.1610, 0.0420), (0.1605, MOUTH), (0.1115, MOUTH)], 0.0140)
cut(house, box((0, MAG_Y, MOUTH), (0.0232, 0.0345, 0.030)))
g.add("body", "steel", soft(house, 0.0022, 2))
g.add("body", "dark", box((0, MAG_Y, MOUTH + 0.0146), (0.0228, 0.0340, 0.0010)))


def collar(z, proud, tall):
    """A rib running right round the housing."""
    path = [(-0.0140, 0.1115, z), (0.0140, 0.1115, z), (0.0140, 0.1605, z), (-0.0140, 0.1605, z), (-0.0140, 0.1115, z)]
    out = []
    for a, b in zip(path, path[1:]):
        way = (Vector(b) - Vector(a)).normalized()
        out.append(soft(sweep([tuple(Vector(a) - way * proud), tuple(Vector(b) + way * proud)], flat_section(proud * 2, tall), up=way.cross(Vector((0, 0, 1)))), 0.0007))
    return out


for z in (-0.0050, -0.0160, -0.0270):
    g.add("body", "steel", *collar(z, 0.0007, 0.0046))
g.add("body", "steel", *collar(MOUTH + 0.0024, 0.0012, 0.0048))
g.add("body", "steel_grey", soft(lathe((-0.0135, 0.1260, 0.0110), (-0.0196, 0.1260, 0.0110), [(0, 0.0068), (0.0048, 0.0068), (0.0061, 0.0056)], 20), 0.0004))
for i in range(3):
    g.add("body", "steel", box((-0.0196, 0.1260, 0.0084 + i * 0.0026), (0.0008, 0.0090, 0.0009)))
g.add("body", "steel", soft(prism([(0.1135, 0.0010), (0.1385, 0.0010), (0.1385, 0.0210), (0.1135, 0.0210)], 0.0010, -0.0144), 0.0006))
g.add("body", "steel_grey", screw((0.0138, 0.1490, 0.0110), (1, 0, 0), 0.0032, 0.0008, "slot"))
g.add("body", "dark", text("MP40  9mm", (0.01405, MAG_Y, 0.0250), 0.0062, (1, 0, 0), (0, 1, 0), 0.00006))

# ---------------------------------------------------------------- sling loops, on the left
g.add("body", "steel_grey", wire([(-0.016, 0.184, 0.040), (-0.025, 0.184, 0.041), (-0.029, 0.184, 0.050), (-0.025, 0.184, 0.060), (-0.016, 0.184, 0.060)], 0.0017, 8, 4, (0, 1, 0)))
g.add("body", "steel_grey", wire([(-0.012, -0.164, 0.008), (-0.026, -0.164, 0.008), (-0.028, -0.164, 0.024), (-0.012, -0.164, 0.026)], 0.0017, 8, 4, (0, 1, 0)))

# ---------------------------------------------------------------- stock: hinge, two arms, braces and butt plate
hinge = prism([(-0.180, 0.0030), (-0.146, 0.0030), (-0.146, 0.0340), (-0.168, 0.0370), (-0.180, 0.0300)], 0.0150)
g.add("body", "steel", soft(hinge, 0.0022, 2))
g.add("body", "steel_grey", rod((-0.0205, -0.168, 0.0130), (0.0205, -0.168, 0.0130), 0.0054, n=18))
# The button that lets the stock fold.
g.add("body", "steel_grey", knob((0, -0.172, 0.0300), (0, -0.188, 0.0300), 0.0066, 16, 0.0007))
for s in (-1, 1):
    g.add("body", "steel_grey", screw((s * 0.0204, -0.168, 0.0130), (s, 0, 0), 0.0040, 0.0012, "slot"))
    arm = [(s * 0.0176, -0.170, 0.0130), (s * 0.0176, -0.200, 0.0090), (s * 0.0164, -0.388, -0.0090)]
    g.add("body", "steel", soft(sweep(smooth_path(arm, 6), [(c * 0.0040, h * 0.0064) for c, h in ((1, 0.5), (0.5, 1), (-0.5, 1), (-1, 0.5), (-1, -0.5), (-0.5, -1), (0.5, -1), (1, -0.5))]), 0.0008))
    g.add("body", "steel_grey", screw((s * 0.0200, -0.384, -0.0086), (s, 0, 0), 0.0050, 0.0012, "plain"))
for y, z in ((-0.232, 0.0060), (-0.362, -0.0064)):
    g.add("body", "steel", rod((-0.0170, y, z), (0.0170, y, z), 0.0034, n=12))
# The butt plate: a curved stamping with turned-in sides and grooves across it.
BUTT = [(-0.3900, 0.0280), (-0.3985, 0.0140), (-0.4005, -0.0140), (-0.3970, -0.0440), (-0.3880, -0.0640)]
spine = smooth_path(BUTT, 6)
g.add("body", "steel", soft(sweep([(0, y, z) for y, z in spine], flat_section(0.0350, 0.0046)), 0.0016, 2))
for s in (-1, 1):
    g.add("body", "steel", soft(prism(spine + [(-0.3790, -0.0560), (-0.3830, -0.0100), (-0.3800, 0.0200)], 0.0016, s * 0.0184), 0.0008))
for z in (0.004, -0.008, -0.020, -0.032, -0.044):
    g.add("body", "steel_grey", soft(box((0, -0.4022 + (0.0014 if z < -0.035 else 0.0), z), (0.0260, 0.0018, 0.0034)), 0.0006))

# ---------------------------------------------------------------- magazine: straight, grooved, single feed
body, plate = magazine(MAG_Y, MAG_TOP, MAG_LONG, depth=0.0165, half=0.0110, ribs=((-0.56, -0.20), (0.14, 0.50)), base=0.0070, flare=0.0018)
g.add("magazine", "steel", body)
g.add("magazine", "steel_grey", plate)
# Witness holes down the back, the two lips and the top round in the middle.
for i in range(5):
    z = MAG_TOP - 0.110 - i * 0.026
    g.add("magazine", "dark", rod((-0.0112, MAG_Y - 0.0080, z), (-0.0108, MAG_Y - 0.0080, z), 0.0022, n=10))
    g.add("magazine", "dark", rod((0.0112, MAG_Y - 0.0080, z), (0.0108, MAG_Y - 0.0080, z), 0.0022, n=10))
for s in (-1, 1):
    g.add("magazine", "steel_grey", soft(box((s * 0.0072, MAG_Y - 0.002, MAG_TOP + 0.0024), (0.0030, 0.0270, 0.0062), (0, s * -32, 0)), 0.0006))
cartridge(g, "magazine", (0.0, MAG_Y - 0.0140, MAG_TOP + 0.0040), "9mm")
cartridge(g, "round", (0.0, 0.0, 0.0), "9mm")

for name, at in {"sight_rear": (0, REAR_Y, SIGHT), "sight_front": (0, FRONT_Y, SIGHT), "muzzle": (0, MUZZLE, BORE), "port": (0.019, 0.130, BORE + 0.002),
                 "handle": (-0.040, KNOB_Y, BORE), "grip": grip_at, "guard": (0, 0.136, -0.014), "load_point": (0, MAG_Y, -0.128),
                 "trigger_pivot": (0, 0.001, 0.008)}.items():
    g.point(name, at)
g.finish(2048, hold="MAGAZINE", feed="BOX", chamber="HANDLE_LEFT", handle_pull=(0, -0.070, 0), load_way=(0, 0, -1),
         bolt_travel=0.070, locks_open=False, eye_relief=0.27, grip_lean=16, guard_half=0.0150, flash=0.6, brass=1)
