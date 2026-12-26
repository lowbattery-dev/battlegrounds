"""China Lake: pump-action 40 mm launcher. Fat short barrel over its tube, slab receiver, walnut stock and ribbed pump, ladder sight."""
import os, sys, math
sys.path.insert(0, os.path.dirname(__file__))
from _snipers import *

# Real measure: 875 mm overall, 357 mm barrel of 40 mm bore, tube magazine underneath, 40x46 mm grenades.
BUTT, MUZZLE = -0.360, 0.515
BORE, TUBE_Z = 0.060, 0.008
BARREL_R, TUBE_R = 0.0245, 0.0228
BACK, FRONT, HALF = -0.092, 0.168, 0.0285
TOP = 0.0900
PUMP_Y, PUMP_END = 0.262, 0.402
TUBE_END = 0.478
LADDER_Y, SIGHT = 0.192, 0.1180
REAR_Y, BEAD_Y = -0.040, MUZZLE - 0.016

g = Gun("chinalake")

# ---------------------------------------------------------------- slab-sided receiver
shell = prism([(BACK, 0.020), (BACK + 0.012, 0.012), (0.050, 0.012), (0.070, -0.016), (FRONT - 0.010, -0.016), (FRONT, -0.004), (FRONT, TOP - 0.008),
               (FRONT - 0.010, TOP), (-0.052, TOP), (BACK, 0.072)], HALF)
eject = box((HALF, 0.072, 0.056), (0.030, 0.108, 0.046))
gate = box((0, 0.108, -0.016), (0.043, 0.106, 0.030))
slides = [bevel(box((s * HALF, 0.114, 0.0040), (0.0030, 0.090, 0.0085)), 0.0013, 2) for s in (-1, 1)]
cut(shell, eject, gate, *slides)
g.add("body", "steel", bevel(shell, 0.0036, 2))
# Inside the two openings: darkness, the lifter under, the bolt face at the side.
g.add("body", "dark", box((-0.004, 0.072, 0.056), (0.038, 0.114, 0.048)), box((0, 0.108, 0.000), (0.043, 0.108, 0.006)))
g.add("body", "steel_grey", bevel(box((0, 0.090, -0.0060), (0.030, 0.064, 0.0036), (-7, 0, 0)), 0.0012, 2))
g.add("bolt", "bright", bevel(rod((0.0100, 0.018, 0.056), (0.0100, 0.122, 0.056), 0.0180, n=28), 0.0016, 2))
g.add("bolt", "steel_grey", bevel(box((0.0274, 0.060, 0.059), (0.0036, 0.052, 0.0090)), 0.0009, 2))
g.add("bolt", "dark", rod((0.0272, 0.104, 0.050), (0.0286, 0.104, 0.050), 0.0038, n=12))
# Side plates, rivets and screws.
for s in (-1, 1):
    plate = prism([(-0.074, 0.028), (0.006, 0.028), (0.014, 0.038), (0.006, 0.070), (-0.052, 0.070), (-0.074, 0.058)], 0.0012, s * (HALF + 0.0004))
    g.add("body", "steel", bevel(plate, 0.0007, 2))
    for y, z, x in ((-0.064, 0.040, HALF + 0.0015), (-0.006, 0.060, HALF + 0.0015), (-0.076, 0.022, HALF), (0.040, 0.020, HALF), (0.150, -0.006, HALF), (0.152, 0.074, HALF), (0.070, 0.0835, HALF), (-0.036, 0.0810, HALF)):
        g.add("body", "steel_grey", screw((s * (x - 0.0002), y, z), (s, 0, 0), 0.0046, 0.0013, "slot" if y < 0 else "plain"))
g.add("body", "white_paint", text("CL 0107", (-HALF - 0.0018, -0.034, 0.0490), 0.0075, (-1, 0, 0), (0, -1, 0), 0.00005))
g.add("body", "white_paint", text("40 MM", (-HALF - 0.00005, 0.088, 0.0560), 0.0095, (-1, 0, 0), (0, -1, 0), 0.00005))
g.add("body", "steel", bevel(box((0, 0.064, TOP - 0.0002), (0.022, 0.150, 0.0045)), 0.0012, 2))
# Cross bolt safety and the action release by the guard.
g.add("body", "steel_grey", rod((-HALF - 0.004, 0.038, 0.030), (HALF + 0.004, 0.038, 0.030), 0.0055, n=16))
g.add("body", "red_paint", rod((-HALF - 0.0042, 0.038, 0.030), (-HALF - 0.0046, 0.038, 0.030), 0.0026, n=10))
g.add("body", "steel_grey", bevel(prism([(0.052, 0.012), (0.066, 0.012), (0.060, -0.012), (0.054, -0.010)], 0.0030, -0.012), 0.0010, 2))

# ---------------------------------------------------------------- the fat barrel, the tube under it and what ties them
barrel = turned(0, BORE, FRONT - 0.004, [(FRONT - 0.004, 0.0285), (FRONT + 0.028, 0.0285), (FRONT + 0.032, BARREL_R), (MUZZLE - 0.016, BARREL_R),
                                        (MUZZLE - 0.014, 0.0266), (MUZZLE - 0.002, 0.0266), (MUZZLE, 0.0254), (MUZZLE, 0.0206), (MUZZLE - 0.070, 0.0200)], 36)
g.add("body", "steel", bevel(barrel, 0.0008, 2, 40))
g.add("body", "dark", rod((0, MUZZLE - 0.064, BORE), (0, MUZZLE - 0.060, BORE), 0.0201, n=28))
# Rifling grooves seen in the mouth.
for i in range(10):
    a = math.tau * i / 10
    off = Vector((math.cos(a), 0, math.sin(a))) * 0.0202
    g.add("body", "dark", rod((off.x, MUZZLE - 0.060, BORE + off.z), (off.x, MUZZLE - 0.0015, BORE + off.z), 0.0010, n=6))
g.add("body", "steel", turned(0, TUBE_Z, FRONT - 0.004, [(FRONT - 0.004, TUBE_R), (TUBE_END - 0.020, TUBE_R), (TUBE_END - 0.018, TUBE_R + 0.0016), (TUBE_END - 0.004, TUBE_R + 0.0016), (TUBE_END - 0.004, TUBE_R - 0.002)], 32))
g.add("body", "steel_grey", knob((0, TUBE_END - 0.004, TUBE_Z), (0, TUBE_END + 0.012, TUBE_Z), TUBE_R - 0.001, 16, 0.0012))
# The band round both, with its screw and sling swivel.
for y in (0.446,):
    band = loft([section(y + d, 0.0285, BORE + 0.0285, TUBE_Z - 0.0268, 2.4) for d in (-0.010, 0.010)])
    cut(band, rod((0, y - 0.03, BORE), (0, y + 0.03, BORE), BARREL_R - 0.0004, n=36), rod((0, y - 0.03, TUBE_Z), (0, y + 0.03, TUBE_Z), TUBE_R - 0.0004, n=32))
    g.add("body", "steel", bevel(band, 0.0014, 2, 40))
    for s in (-1, 1):
        g.add("body", "steel_grey", screw((s * 0.0222, y, 0.0340), (s, 0, 0), 0.0050, 0.0016, "slot"))
    g.add("body", "steel_grey", sling_loop((0, y, TUBE_Z - 0.0262), 0.026, 0.016, 0.0020))

# ---------------------------------------------------------------- ribbed walnut pump with its action bars
rows = [(PUMP_Y, 0.0270, 0.0300, -0.0200), (PUMP_Y + 0.004, 0.0300, 0.0330, -0.0235)]
y = PUMP_Y + 0.014
while y < PUMP_END - 0.020:
    rows += [(y, 0.0312, 0.0340, -0.0248), (y + 0.0030, 0.0282, 0.0322, -0.0214), (y + 0.0062, 0.0282, 0.0322, -0.0214), (y + 0.0092, 0.0312, 0.0340, -0.0248)]
    y += 0.0142
rows += [(PUMP_END - 0.006, 0.0308, 0.0336, -0.0240), (PUMP_END, 0.0262, 0.0300, -0.0190)]
wood = stock_of(rows, 2.5, 32)
cut(wood, rod((0, PUMP_Y - 0.02, TUBE_Z), (0, PUMP_END + 0.02, TUBE_Z), TUBE_R + 0.0004, n=32), rod((0, PUMP_Y - 0.02, BORE), (0, PUMP_END + 0.02, BORE), BARREL_R + 0.0016, n=32))
g.add("pump", "wood", bevel(wood, 0.0008, 1, 40))
for s in (-1, 1):
    g.add("pump", "steel_grey", bevel(box((s * (TUBE_R + 0.0026), 0.214, TUBE_Z - 0.0040), (0.0046, 0.104, 0.0075)), 0.0011, 2))
g.add("pump", "steel", bevel(pipe((0, PUMP_Y + 0.002, TUBE_Z), (0, PUMP_Y - 0.008, TUBE_Z), TUBE_R + 0.0030, TUBE_R + 0.0002, depth=0.008), 0.0008, 2))

# ---------------------------------------------------------------- guard and trigger
bow = sweep([(0, y, z) for y, z in smooth_path([(-0.0300, 0.0140), (-0.0290, -0.0080), (-0.0180, -0.0240), (0.0040, -0.0280), (0.0260, -0.0255), (0.0420, -0.0120), (0.0480, 0.0130)], 4)],
            flat_section(0.0150, 0.0032))
g.add("body", "steel", bevel(bow, 0.0008, 2))
g.add("trigger", "steel_grey", trigger(top=0.015, bottom=-0.0180, half=0.0040))

# ---------------------------------------------------------------- walnut stock with a shotgun wrist
top_line = smooth_path([(BACK - 0.004, 0.0660), (-0.120, 0.0440), (-0.150, 0.0350), (-0.180, 0.0400), (-0.215, 0.0520), (-0.280, 0.0445), (BUTT + 0.010, 0.0330)], 4)
low_line = smooth_path([(BUTT + 0.010, -0.0980), (-0.290, -0.0780), (-0.210, -0.0560), (-0.160, -0.0400), (-0.130, -0.0370), (-0.112, -0.0300), (-0.092, -0.0140), (-0.062, 0.0060), (BACK + 0.030, 0.0140)], 4)


def edge(line, y):
    """Height of an outline at y."""
    pts = sorted(line)
    return float(np.interp(y, [p[0] for p in pts], [p[1] for p in pts]))


cuts = [(y, w, edge(top_line, y), edge(low_line, y)) for y, w in ((BUTT + 0.010, 0.0222), (-0.310, 0.0228), (-0.265, 0.0222), (-0.215, 0.0212), (-0.180, 0.0180),
        (-0.150, 0.0165), (-0.130, 0.0172), (-0.112, 0.0180), (-0.100, 0.0196), (-0.089, 0.0228))]
g.add("body", "wood", bevel(stock_of(cuts, 2.9, 36), 0.0010, 2, 42))
for s in (-1, 1):
    patch = loft([oval((s * 0.0174, y, z), 0.0013, d, n=22) for y, z, d in ((-0.162, -0.008, 0.010), (-0.140, 0.000, 0.022), (-0.112, 0.008, 0.020), (-0.096, 0.020, 0.010))])
    g.add("body", "wood_checker", bevel(patch, 0.0007, 1, 45))
# The tang strap over the wrist and the screws through the stock.
tang = sweep([(0, y, edge(top_line, y) + 0.0002) for y in (-0.094, -0.108, -0.122, -0.136, -0.150)], flat_section(0.0150, 0.0032))
g.add("body", "steel", bevel(tang, 0.0010, 2))
for y in (-0.108, -0.142):
    g.add("body", "steel_grey", screw((0, y, edge(top_line, y) + 0.0016), (0, 0, 1), 0.0038, 0.0008, "slot"))
plate = loft([section(y, w, t, b, 3.0) for y, w, t, b in ((BUTT + 0.0105, 0.0232, 0.0342, -0.0992), (BUTT + 0.0028, 0.0232, 0.0342, -0.0992), (BUTT, 0.0205, 0.0315, -0.0962))])
g.add("body", "rubber_ribs", bevel(plate, 0.0012, 2))
for s in (-1, 1):
    g.add("body", "steel_grey", screw((s * 0.0218, -0.296, -0.050), (s, 0, 0), 0.0058, 0.0012, "slot"))
g.add("body", "steel_grey", sling_loop((0, -0.285, -0.0755), 0.026, 0.016, 0.0020))

# ---------------------------------------------------------------- sights: rear notch, tall folding leaf, front bead
g.add("body", "steel", bevel(prism([(REAR_Y - 0.020, TOP - 0.002), (REAR_Y + 0.024, TOP - 0.002), (REAR_Y + 0.008, SIGHT - 0.012), (REAR_Y - 0.008, SIGHT - 0.012)], 0.0080), 0.0014, 2))
blade = box((0, REAR_Y, SIGHT - 0.0065), (0.0180, 0.0050, 0.0130))
cut(blade, box((0, REAR_Y, SIGHT + 0.0010), (0.0058, 0.02, 0.0080)))
g.add("body", "steel", bevel(blade, 0.0006, 2))
# The leaf: a clamp on the barrel, a hinge, two graduated posts and a sliding bar below the line.
LOW_BAR, HIGH, WIDE = SIGHT - 0.0200, 0.1940, 0.0200
g.add("body", "steel", bevel(turned(0, BORE, LADDER_Y - 0.016, [(LADDER_Y - 0.016, BARREL_R + 0.0016), (LADDER_Y - 0.014, BARREL_R + 0.0036), (LADDER_Y + 0.014, BARREL_R + 0.0036), (LADDER_Y + 0.016, BARREL_R + 0.0016)], 32), 0.0008, 1, 40))
g.add("body", "steel", bevel(box((0, LADDER_Y, BORE + BARREL_R + 0.0045), (0.046, 0.020, 0.0070)), 0.0016, 2))
g.add("body", "steel_grey", rod((-0.0260, LADDER_Y, BORE + BARREL_R + 0.0075), (0.0260, LADDER_Y, BORE + BARREL_R + 0.0075), 0.0034, n=14))
for s in (-1, 1):
    g.add("body", "steel", bevel(box((s * WIDE, LADDER_Y, (BORE + BARREL_R + 0.006 + HIGH) / 2), (0.0050, 0.0042, HIGH - BORE - BARREL_R - 0.006)), 0.0010, 2))
    for i in range(9):
        z = LOW_BAR + 0.010 + i * 0.0072
        g.add("body", "white_paint", box((s * WIDE, LADDER_Y - 0.00215, z), (0.0034 if i % 2 == 0 else 0.0020, 0.0002, 0.0009)))
g.add("body", "steel", bevel(box((0, LADDER_Y, HIGH), (WIDE * 2 + 0.0050, 0.0050, 0.0056)), 0.0012, 2))
slide = box((0, LADDER_Y - 0.001, LOW_BAR), (WIDE * 2 + 0.0100, 0.0064, 0.0078))
cut(slide, box((0, LADDER_Y, LOW_BAR + 0.0040), (0.0070, 0.02, 0.0050)))
g.add("body", "steel_grey", bevel(slide, 0.0008, 2))
for s in (-1, 1):
    g.add("body", "steel_grey", knob((s * 0.0250, LADDER_Y - 0.001, LOW_BAR), (s * 0.0305, LADDER_Y - 0.001, LOW_BAR), 0.0050, 12))
# Front bead on a tall blade, on its own band.
g.add("body", "steel", bevel(prism([(BEAD_Y - 0.012, BORE + 0.022), (BEAD_Y + 0.010, BORE + 0.022), (BEAD_Y + 0.003, SIGHT - 0.003), (BEAD_Y - 0.003, SIGHT - 0.003)], 0.0020), 0.0005, 1))
g.add("body", "bright", rod((0, BEAD_Y - 0.003, SIGHT - 0.0024), (0, BEAD_Y + 0.003, SIGHT - 0.0024), 0.0024, n=14))


# ---------------------------------------------------------------- one 40 mm grenade: alloy case, gold rounded nose
# Gilding that stays gold under a dull sky: a mirror metal would only show the dark around it.
SURFACES["gilding"] = dict(SURFACES["brass"], base=(0.95, 0.66, 0.18), worn=(1.0, 0.80, 0.34), metal=0.45, worn_metal=0.55, rough=(0.30, 0.45))


def grenade(part):
    case = turned(0, 0, 0.0, [(0.0, 0.0196), (0.0012, 0.0214), (0.0050, 0.0214), (0.0060, 0.0203), (0.0400, 0.0203), (0.0420, 0.0196), (0.0460, 0.0196)], 28)
    g.add(part, "bright", bevel(case, 0.0005, 1, 40))
    g.add(part, "brass", turned(0, 0, -0.0004, [(-0.0004, 0.0052), (0.0008, 0.0052)], 16))
    g.add(part, "copper", turned(0, 0, 0.0455, [(0.0455, 0.0207), (0.0530, 0.0207), (0.0535, 0.0200)], 28))
    g.add(part, "gilding", turned(0, 0, 0.0532, [(0.0532, 0.0203), (0.0640, 0.0202), (0.0740, 0.0188), (0.0830, 0.0160), (0.0905, 0.0118), (0.0960, 0.0068), (0.0985, 0.0028), (0.0990, 0.0002)], 28))


grenade("round")

for name, at in {"sight_rear": (0, REAR_Y, SIGHT), "sight_front": (0, BEAD_Y, SIGHT), "muzzle": (0, MUZZLE, BORE),
                 "handle": (0, (PUMP_Y + PUMP_END) / 2, -0.024), "grip": (0, -0.100, 0.006), "guard": (0, (PUMP_Y + PUMP_END) / 2, -0.0245),
                 "load_point": (0, 0.108, -0.018), "trigger_pivot": (0, 0.002, 0.015)}.items():
    g.point(name, at)
g.finish(2048, hold="PUMP", feed="SHELLS", chamber="PUMP", load_way=(0, 0, -1), pump_travel=0.085, bolt_travel=0.085,
         locks_open=False, eye_relief=0.24, grip_lean=60, guard_half=0.0312, flash=0.8, brass=2)
