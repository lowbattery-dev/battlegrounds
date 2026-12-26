"""M72 LAW: the throw-away 66 mm rocket tube, pulled out ready to fire. 0.89 m."""
import os, sys, math
sys.path.insert(0, os.path.dirname(__file__))
from _heavy import *

# Real sizes (m): 0.89 extended. The front (outer) tube carries the sights and the trigger and is 76 mm
# across; the rear (inner) tube that slides out of it is 68 mm. The sight line is 50 mm over the tube.
g = Gun("m72law")
AXIS = 0.0300
OUTER, INNER = 0.0390, 0.0345
BACK, JOIN, FRONT = -0.366, -0.100, 0.524
SIGHT = 0.1220
TOP = AXIS + OUTER


def tube(y0, y1, outer, inner):
    return lathe((0, y0, AXIS), (0, y1, AXIS), [(0, inner), (0, outer), (y1 - y0, outer), (y1 - y0, inner)], 48)


# ---------------------------------------------------------------- the two tubes and their collars
g.add("body", "paint_olive", bevel(tube(JOIN, FRONT, OUTER, 0.0358), 0.0008, 2, 40))
g.add("body", "paint_olive", bevel(tube(BACK, JOIN + 0.012, INNER, 0.0318), 0.0006, 2, 40))
g.add("body", "dark", rod((0, 0.180, AXIS), (0, 0.182, AXIS), 0.0360, n=32), rod((0, -0.180, AXIS), (0, -0.182, AXIS), 0.0320, n=32))
for y0, y1, r in ((JOIN - 0.004, JOIN + 0.034, OUTER + 0.0042), (FRONT - 0.026, FRONT, OUTER + 0.0046), (BACK, BACK + 0.028, INNER + 0.0050)):
    collar = lathe((0, y0, AXIS), (0, y1, AXIS), [(0, r - 0.004), (0, r - 0.0012), (0.0016, r), (y1 - y0 - 0.0016, r), (y1 - y0, r - 0.0012), (y1 - y0, r - 0.004)], 48)
    g.add("body", "paint_olive", bevel(collar, 0.0006, 1, 40))
# Stiffening rings and the latch dimples that lock the tubes.
for y in (0.045, 0.300, 0.392):
    g.add("body", "paint_olive", bevel(tube(y, y + 0.007, OUTER + 0.0012, OUTER - 0.002), 0.0006, 1, 40))
for y in (-0.145, -0.250):
    g.add("body", "steel_grey", screw((-INNER * 0.766, y, AXIS + INNER * 0.643), (-0.766, 0, 0.643), 0.0055, 0.0010, "plain"))

# ---------------------------------------------------------------- the front and rear covers, hung open
for y, r, tilt in ((FRONT + 0.004, OUTER + 0.005, 1), (BACK - 0.004, INNER + 0.006, -1)):
    hinge = (0, y - tilt * 0.004, AXIS - r + 0.004)
    lid = lathe((0, y - 0.005, AXIS - r * 2 + 0.006), (0, y + 0.005, AXIS - r * 2 + 0.006), [(0, r - 0.006), (0.002, r), (0.008, r), (0.010, r - 0.006)], 40)
    g.add("body", "paint_olive", bevel(turn(lid, -tilt * 24, "X", hinge), 0.0008, 2, 40))
    g.add("body", "steel", rod((-0.016, hinge[1], hinge[2]), (0.016, hinge[1], hinge[2]), 0.0045, n=14))
    g.add("body", "steel_grey", screw((-0.018, hinge[1], hinge[2]), (-1, 0, 0), 0.0038, 0.0008, "slot"))

# ---------------------------------------------------------------- trigger housing on top
deck = prism([(-0.078, TOP - 0.005), (0.092, TOP - 0.005), (0.078, TOP + 0.0085), (-0.064, TOP + 0.0085)], 0.0155)
g.add("body", "paint_olive", bevel(deck, 0.0022, 3))
for s in (-1, 1):
    for y in (-0.056, 0.062):
        g.add("body", "steel_grey", screw((s * 0.0155, y, TOP + 0.0025), (s, 0, 0), 0.0032, 0.0008, "slot"))
# The rubber trigger pad the fingers press down, and the pull-out safety behind it.
pad = loft([oval((0, y, TOP + 0.0092), w, h, n=24, power=2.6) for y, w, h in ((-0.016, 0.0080, 0.0018), (-0.010, 0.0112, 0.0048), (0.020, 0.0112, 0.0052), (0.030, 0.0080, 0.0018))])
g.add("trigger", "rubber_ribs", bevel(pad, 0.0006, 1, 40))
g.add("body", "steel", bevel(box((0, -0.0355, TOP + 0.0105), (0.020, 0.022, 0.0050)), 0.0012, 2))
g.add("body", "red_paint", bevel(box((0, -0.0300, TOP + 0.0135), (0.012, 0.0045, 0.0018)), 0.0004, 1))
g.add("body", "white_paint", text("ARM", (-0.0157, -0.033, TOP + 0.0030), 0.0056, (-1, 0, 0), (0, -1, 0), 0.0001),
      text("SAFE", (-0.0157, 0.012, TOP + 0.0030), 0.0056, (-1, 0, 0), (0, -1, 0), 0.0001))

# ---------------------------------------------------------------- pop-up rear peep
g.add("body", "steel", bevel(box((0, -0.062, TOP + 0.0115), (0.024, 0.018, 0.0070)), 0.0014, 2))
g.add("body", "steel_grey", rod((-0.0135, -0.062, TOP + 0.0130), (0.0135, -0.062, TOP + 0.0130), 0.0028, n=14))
g.add("body", "steel", *peep(-0.062, SIGHT, 0.0050, 0.0098, 0.0036, TOP + 0.0130))

# ---------------------------------------------------------------- pop-up front sight: a framed pane with range marks
FY, HALFW = 0.355, 0.0250
g.add("body", "paint_olive", bevel(prism([(FY - 0.030, TOP - 0.004), (FY + 0.030, TOP - 0.004), (FY + 0.020, TOP + 0.008), (FY - 0.020, TOP + 0.008)], 0.0180), 0.0018, 2))
g.add("body", "steel_grey", rod((-0.028, FY, TOP + 0.0095), (0.028, FY, TOP + 0.0095), 0.0036, n=14))
frame = [(-HALFW, FY, TOP + 0.010), (-HALFW, FY, SIGHT + 0.014), (-HALFW + 0.006, FY, SIGHT + 0.022), (HALFW - 0.006, FY, SIGHT + 0.022),
         (HALFW, FY, SIGHT + 0.014), (HALFW, FY, TOP + 0.010)]
g.add("body", "steel", bevel(sweep(frame, flat_section(0.0046, 0.0042), up=(0, 1, 0)), 0.0008, 1))
# The post to lay on the target, with the lead and range bars under it.
g.add("body", "steel", rod((0, FY, TOP + 0.009), (0, FY, SIGHT), 0.0014, 0.0011, n=10))
for z, w in ((SIGHT - 0.0090, 0.0090), (SIGHT - 0.0180, 0.0130), (SIGHT - 0.0270, 0.0170)):
    g.add("body", "steel", rod((-w, FY, z), (w, FY, z), 0.00055, n=6))
for s in (-1, 1):
    g.add("body", "steel", rod((s * 0.0130, FY, TOP + 0.012), (s * 0.0130, FY, SIGHT + 0.022), 0.0005, n=6))

# ---------------------------------------------------------------- sling
for y, r in ((0.450, OUTER), (-0.305, INNER)):
    g.add("body", "steel", tube(y - 0.009, y + 0.009, r + 0.0022, r - 0.001))
    g.add("body", "steel_grey", bevel(box((-r - 0.0050, y, AXIS), (0.0065, 0.016, 0.030)), 0.0018, 2))
g.add("body", "cloth", strap([(-0.049, 0.450, AXIS), (-0.050, 0.390, AXIS - 0.022), (-0.048, 0.230, AXIS - 0.050), (-0.049, 0.050, AXIS - 0.064),
    (-0.048, -0.150, AXIS - 0.052), (-0.045, -0.260, AXIS - 0.022), (-0.044, -0.305, AXIS)], up=(0, 0, 1)))

# ---------------------------------------------------------------- stencils
for words, y, angle, high, colour in (
        ("ROCKET, HE, 66 MM", 0.205, 156, 0.0115, "yellow_paint"), ("LOT BG-72-0413", 0.205, 137, 0.0075, "yellow_paint"),
        ("AIM AT TARGET  >>>", 0.180, 180, 0.0085, "white_paint"), ("THIS END FRONT  >", 0.425, 160, 0.0080, "white_paint")):
    g.add("body", colour, stencil(words, y, angle, OUTER, high, AXIS))
for words, y, angle, high, colour in (("DANGER  REAR BLAST", -0.225, 156, 0.0100, "yellow_paint"), ("< KEEP CLEAR", -0.225, 135, 0.0080, "yellow_paint"),
        ("FIRE ONCE, THEN DISCARD", -0.205, 180, 0.0068, "white_paint")):
    g.add("body", colour, stencil(words, y, angle, INNER, high, AXIS))
for y in (0.085, 0.092):
    g.add("body", "yellow_paint", tube(y, y + 0.0035, OUTER + 0.0002, OUTER - 0.001))

for name, at in {"sight_rear": (0, -0.062, SIGHT), "sight_front": (0, FY, SIGHT), "muzzle": (0, FRONT, AXIS), "breech": (0, BACK, AXIS),
                 "grip": (0, -0.020, -0.002), "guard": (0, 0.235, AXIS - OUTER), "load_point": (0, 0.120, AXIS - OUTER), "trigger_pivot": (0, 0.030, TOP + 0.006)}.items():
    g.point(name, at)
finish(g, 2048, hold="TUBE", feed="SWAP", chamber="NONE", locks_open=False, flash=1.8, peep=0.0050,
    eye_relief=0.20, grip_lean=68, stock_wrist=True, guard_half=OUTER)
