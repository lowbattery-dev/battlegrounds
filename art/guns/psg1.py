"""PSG1: the G3 made into a marksman's rifle. Long free barrel, 6x42 glass on a claw mount, adjustable stock."""
import os, sys, math
sys.path.insert(0, os.path.dirname(__file__))
from _hk import *

# Real measure: 1.23 m overall, 650 mm heavy barrel, 6x42 telescope, 5-round magazine.
BUTT, MUZZLE = -0.420, 0.810
BACK, FRONT = -0.118, 0.172
GUARD_END, TUBE_END = 0.392, 0.425
SCOPE_Z, EYE, OBJECTIVE = 0.150, -0.135, 0.188
MOUNTS = (-0.040, 0.078)
MAG_Y, MAG_TOP, MAG_DEPTH, MAG_LONG = 0.105, 0.040, 0.0362, 0.088
LOW = 0.0215                          # underside of the handguard

g = Gun("psg1")

# ---------------------------------------------------------------- receiver, lever, grip frame
receiver(g, BACK, FRONT, mark="PSG1")
end_cap(g, BACK, loop=False)
cocking_tube(g, FRONT - 0.002, TUBE_END, (0.212, 0.322))
handle_at = cocking_lever(g, 0.315)
grip_frame(g, -0.084, 0.054, swell=1.16)
magazine_well(g, MAG_Y, MAG_DEPTH)
# The stiffening strap welded along the lower flank, and the silent bolt closer behind the port.
for s in (-1, 1):
    g.add("body", "steel", bevel(prism([(-0.090, 0.0360), (0.160, 0.0360), (0.150, 0.0455), (-0.082, 0.0455)], 0.0009, s * (HALF + 0.0004)), 0.0005, 2))
g.add("body", "steel", lathe((HALF - 0.002, 0.006, 0.0630), (HALF + 0.010, 0.004, 0.0630), [(0, 0.0110), (0.008, 0.0110), (0.009, 0.0092), (0.012, 0.0092)], 24))
g.add("body", "steel_grey", knob((HALF + 0.0095, 0.0043, 0.0630), (HALF + 0.0150, 0.0036, 0.0630), 0.0080, 14))

# The palm shelf under the target grip, and the screw that sets its height.

plan = lambda z, hx, hy, y: [(hx * math.copysign(abs(math.cos(a)) ** 0.75, math.cos(a)), y + hy * math.copysign(abs(math.sin(a)) ** 0.75, math.sin(a)), z + (math.sin(a) * hy) * 0.30)
                              for a in (math.tau * i / 30 for i in range(30))]
g.add("body", "polymer_stipple", bevel(loft([plan(-0.0815, 0.0185, 0.0280, -0.0700), plan(-0.0860, 0.0238, 0.0345, -0.0715), plan(-0.0915, 0.0225, 0.0330, -0.0715)]), 0.0014, 2, 40))
g.add("body", "steel_grey", screw((0, -0.072, -0.0915), (0, 0, -1), 0.0055, 0.0015, "hex"))
# The wide adjustable shoe clamped to the trigger.
face = smooth_path([(0.0100, -0.0150), (0.0050, -0.0075), (0.0032, 0.0015), (0.0048, 0.0090)], 5)
shoe = prism(face + [(y - 0.0030, z) for y, z in reversed(face)], 0.0052)
g.add("trigger", "steel", bevel(shoe, 0.0009, 2))
g.add("trigger", "steel_grey", screw((-0.0052, 0.0035, -0.003), (-1, 0, 0), 0.0018, 0.0006, "hex"))

# ---------------------------------------------------------------- the free-floating heavy barrel
g.add("body", "steel", bevel(lathe((0, FRONT - 0.004, BORE), (0, FRONT + 0.022, BORE), [(0, 0.0195), (0.020, 0.0195), (0.026, 0.016)], 32), 0.0008, 2))
g.add("body", "steel", lathe((0, FRONT, BORE), (0, MUZZLE, BORE), [(0, 0.0150), (0.050, 0.0150), (0.066, 0.0128), (0.300, 0.0122), (0.612, 0.0112), (0.616, 0.0118), (0.636, 0.0118), (0.638, 0.0098), (0.638, 0.0042), (0.622, 0.0042)], 32))
g.add("body", "dark", rod((0, MUZZLE - 0.018, BORE), (0, MUZZLE - 0.014, BORE), 0.0043, n=20))
# Band at the end of the cocking tube, gripping the barrel.
band = prism([(TUBE_END - 0.022, BORE), (TUBE_END - 0.004, BORE), (TUBE_END - 0.004, TUBE_Z), (TUBE_END - 0.022, TUBE_Z)], 0.0095)
g.add("body", "steel", bevel(band, 0.002, 2))
g.add("body", "steel", rod((0, TUBE_END - 0.022, BORE), (0, TUBE_END - 0.004, BORE), 0.0152, n=28), rod((0, TUBE_END - 0.022, TUBE_Z), (0, TUBE_END - 0.004, TUBE_Z), TUBE_R + 0.0014, n=28))


# ---------------------------------------------------------------- slim handguard with its under rail
def fore(y, w, top, bottom, power=3.2):
    return oval((0, y, (top + bottom) / 2), w, (top - bottom) / 2, n=36, power=power)


TOP = 0.0790
guard = loft([fore(FRONT + 0.016, 0.0208, TOP - 0.003, LOW + 0.006), fore(FRONT + 0.026, 0.0232, TOP, LOW), fore(0.300, 0.0228, TOP, LOW),
              fore(GUARD_END - 0.012, 0.0215, TOP, LOW + 0.002), fore(GUARD_END, 0.0190, TOP - 0.004, LOW + 0.008)])
cut(guard, rod((0, FRONT - 0.02, TUBE_Z), (0, GUARD_END + 0.02, TUBE_Z), TUBE_R + 0.0008, n=32),
    box((-0.020, 0.268, TUBE_Z + 0.002), (0.028, 0.120, 0.0115)),
    *[bevel(box((s * 0.0245, 0.287, 0.0600), (0.006, 0.170, 0.0055)), 0.0024, 2) for s in (-1, 1)])
g.add("body", "polymer", bevel(guard, 0.0010, 2, 40))
for s in (-1, 1):
    panel = prism([(0.205, 0.030), (0.372, 0.031), (0.372, 0.049), (0.205, 0.049)], 0.0011, s * 0.0224)
    g.add("body", "polymer_stipple", bevel(panel, 0.0008, 2))
# T-slot rail for the sling stud and a rest.
track = prism([(0.214, LOW + 0.002), (0.376, LOW + 0.002), (0.370, LOW - 0.0055), (0.220, LOW - 0.0055)], 0.0080)
cut(track, box((0, 0.295, LOW - 0.0048), (0.0056, 0.20, 0.0050)))
g.add("body", "steel", bevel(track, 0.0006, 2))
g.add("body", "steel_grey", rod((0, 0.352, LOW - 0.002), (0, 0.352, LOW - 0.012), 0.0048, n=16))
g.add("body", "steel_grey", sling_loop((0, 0.352, LOW - 0.011), 0.018, 0.012, 0.0016))


# ---------------------------------------------------------------- adjustable stock
def butt(y, w, top, bottom, power=3.0):
    return oval((0, y, (top + bottom) / 2), w, (top - bottom) / 2, n=36, power=power)


NECK = BACK - 0.009
g.add("body", "steel", bevel(loft([butt(NECK + 0.0004, 0.0180, 0.0950, 0.0296, 3.6), butt(NECK - 0.014, 0.0190, 0.0920, 0.0250, 3.4)]), 0.0008, 2))
stock = loft([butt(NECK - 0.010, 0.0178, 0.0900, 0.0260, 3.4), butt(NECK - 0.040, 0.0196, 0.0860, 0.0100), butt(-0.200, 0.0204, 0.0830, -0.0120),
              butt(-0.290, 0.0208, 0.0815, -0.0420), butt(-0.366, 0.0212, 0.0810, -0.0630), butt(-0.374, 0.0196, 0.0780, -0.0600)])
# The long relief pressed into each side.
for s in (-1, 1):
    cut(stock, bevel(prism([(-0.215, 0.030), (-0.345, 0.030), (-0.345, -0.030), (-0.300, -0.018)], 0.0045, s * 0.0230), 0.0035, 2))
g.add("body", "polymer", bevel(stock, 0.0012, 2, 40))
# Cheek piece on two posts, with its thumbwheel.
cheek = loft([oval((0, y, z), w, h, n=32, power=2.6) for y, z, w, h in ((-0.205, 0.0915, 0.0130, 0.0070), (-0.213, 0.0920, 0.0196, 0.0120), (-0.262, 0.0925, 0.0222, 0.0135),
                                                                        (-0.330, 0.0925, 0.0222, 0.0130), (-0.342, 0.0915, 0.0190, 0.0100))])
g.add("body", "polymer_stipple", bevel(cheek, 0.0012, 2, 40))
for y in (-0.232, -0.316):
    g.add("body", "steel_grey", rod((0, y, 0.072), (0, y, 0.088), 0.0050, n=16))
g.add("body", "polymer", knob((-0.0195, -0.275, 0.0660), (-0.0300, -0.275, 0.0660), 0.0125, 18))
g.add("body", "steel_grey", screw((-0.0299, -0.275, 0.0660), (-1, 0, 0), 0.0050, 0.0006, "slot"))
# Butt plate standing off on its rods, with the length wheel between.
for z in (0.052, -0.034):
    g.add("body", "steel_grey", rod((0, -0.368, z), (0, -0.396, z), 0.0058, n=18))
g.add("body", "polymer", knob((0, -0.3755, 0.008), (0, -0.3850, 0.008), 0.0210, 24))
g.add("body", "steel_grey", rod((0, -0.370, 0.008), (0, -0.397, 0.008), 0.0050, n=14))
g.add("body", "polymer", bevel(loft([butt(-0.3945, 0.0212, 0.0815, -0.0640), butt(-0.4055, 0.0212, 0.0815, -0.0640)]), 0.0014, 2))
pad = loft([butt(-0.4052, 0.0216, 0.0820, -0.0648), butt(-0.4160, 0.0216, 0.0820, -0.0648), butt(BUTT, 0.0192, 0.0790, -0.0615)])
g.add("body", "rubber_ribs", bevel(pad, 0.0012, 2))
g.add("body", "steel_grey", sling_loop((0, -0.330, -0.0525), 0.022, 0.014, 0.0017))

# ---------------------------------------------------------------- 6x42 telescope
glass = scope(EYE, OBJECTIVE, SCOPE_Z, tube=0.0132, front=0.0255, back=0.0218, turrets=0.012)
g.add("body", "paint_black", *glass["body"])
g.add("body", "steel_grey", *glass["metal"])
g.add("body", "glass", *glass["glass"])
g.add("body", "dark", *glass["dark"])
g.add("body", "rubber", bevel(pipe((0, EYE + 0.004, SCOPE_Z), (0, EYE - 0.012, SCOPE_Z), 0.0228, 0.0186, depth=0.014), 0.0012, 2))
g.add("body", "rubber_ribs", lathe((0, EYE + 0.044, SCOPE_Z), (0, EYE + 0.058, SCOPE_Z), [(0, 0.0185), (0.001, 0.0232), (0.013, 0.0232), (0.014, 0.0190)], 32))
# Illumination battery on the left of the turret block.
g.add("body", "paint_black", knob((-0.0130, 0.012, SCOPE_Z), (-0.0285, 0.012, SCOPE_Z), 0.0085, 14))
g.add("body", "red_paint", rod((-0.0284, 0.012, SCOPE_Z), (-0.0289, 0.012, SCOPE_Z), 0.0026, n=12))
# Range figures round the elevation drum.
for i, mark in enumerate("23456"):
    a = math.radians(-150 + i * 30)
    out = Vector((math.cos(a), math.sin(a), 0))
    at = Vector((0, 0.012, SCOPE_Z + 0.0215)) + out * 0.00870
    g.add("body", "white_paint", text(mark, tuple(at), 0.0042, tuple(out), (-out.y, out.x, 0), 0.00004))

# Claw mount: a ring round the tube on a tapered foot, hooked into the receiver's pressed rails.
for y, lever in zip(MOUNTS, (False, True)):
    ring = rod((0, y - 0.0095, SCOPE_Z), (0, y + 0.0095, SCOPE_Z), 0.0166, n=32)
    cut(ring, rod((0, y - 0.03, SCOPE_Z), (0, y + 0.03, SCOPE_Z), 0.0130, n=32))
    g.add("body", "steel", bevel(ring, 0.0008, 2))
    g.add("body", "steel", bevel(prism([(y - 0.0115, ROOF - 0.001), (y + 0.0115, ROOF - 0.001), (y + 0.0085, SCOPE_Z - 0.0145), (y - 0.0085, SCOPE_Z - 0.0145)], 0.0082), 0.0018, 2))
    g.add("body", "steel", bevel(box((0, y, ROOF + 0.0025), (0.0390, 0.0230, 0.0055)), 0.0012, 2))
    for s in (-1, 1):
        claw = prism([(y - 0.0100, ROOF + 0.004), (y + 0.0100, ROOF + 0.004), (y + 0.0085, 0.0790), (y + 0.0040, 0.0750), (y - 0.0085, 0.0760)], 0.0017, s * (HALF + 0.0016))
        g.add("body", "steel", bevel(claw, 0.0007, 2))
        g.add("body", "steel_grey", screw((s * 0.0166, y, SCOPE_Z), (s, 0, 0), 0.0030, 0.0012, "hex"))
        g.add("body", "steel_grey", screw((s * (HALF + 0.0033), y, 0.0900), (s, 0, 0), 0.0030, 0.0008, "slot"))
    if lever:
        g.add("body", "steel_grey", bevel(prism([(y - 0.030, 0.0870), (y - 0.004, 0.0915), (y + 0.004, 0.0870), (y - 0.004, 0.0820), (y - 0.030, 0.0825)], 0.0018, -HALF - 0.0046), 0.0009, 2))

# ---------------------------------------------------------------- 5-round magazine
body, plate = magazine(MAG_Y, MAG_TOP, MAG_LONG, depth=MAG_DEPTH - 0.0012, half=0.0134, ribs=((-0.58, -0.18), (0.18, 0.58)))
g.add("magazine", "steel", body)
g.add("magazine", "steel_grey", plate)
for s in (-1, 1):
    g.add("magazine", "steel_grey", bevel(box((s * 0.0105, MAG_Y - 0.004, MAG_TOP + 0.003), (0.0042, 0.046, 0.0062), (0, s * -24, 0)), 0.0008, 2))
cartridge(g, "magazine", (0.0016, MAG_Y - 0.0345, MAG_TOP + 0.0040), "7.62x51")
cartridge(g, "round", (0.0, 0.0, 0.0), "7.62x51")

load = magazine_end(MAG_Y, MAG_TOP, MAG_LONG, t=0.075)
for name, at in {"sight_rear": (0, EYE, SCOPE_Z), "sight_front": (0, OBJECTIVE, SCOPE_Z), "muzzle": (0, MUZZLE, BORE), "port": (0.020, 0.062, 0.068),
                 "handle": handle_at, "grip": (0, -0.052, -0.028), "guard": (0, 0.270, LOW), "load_point": (0, load[0], load[1]), "trigger_pivot": (0, 0.002, 0.016)}.items():
    g.point(name, at)
g.finish(2048, hold="GUARD", feed="BOX", chamber="HANDLE_LEFT", handle_pull=(0, -0.090, 0), load_rock=10,
    bolt_travel=0.060, locks_open=False, eye_relief=0.090, grip_lean=18, guard_half=0.0232)
