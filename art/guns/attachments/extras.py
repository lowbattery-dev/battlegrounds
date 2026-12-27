"""The smaller things that go on a gun, baked together into one picture: holographic sight, two short
scopes, muzzle devices, grips, bipod, laser, lamp, stock and cheek pad.

Gun space as in make.py: x right, y towards the muzzle, z up, metres. Each thing has its own origin:
sights, lasers, lamps and pads the middle of the surface they stand on, muzzle devices the muzzle,
under-barrel things the underside of the fore-end, the stock its front end.

Run:  GAME=<game folder> blender -b --factory-startup -t 2 -P art/guns/attachments/extras.py -- [--size 2048]
      add "--preview shape" for quick grey pictures only (the things then lie on top of one another).
"""
import os, sys, math
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from make import *

# The black inside of a tube: matt, so that the eye looks down it and not at it.
SURFACES["matt"] = dict(SURFACES["dark"], rough=(0.9, 0.98), metal=0.0)


class Sheet:
    """One thing's share of the common sheet: its parts and points carry its name."""

    def __init__(self, gun, name):
        self.gun, self.name = gun, name

    def add(self, part, surface, *objects):
        return self.gun.add(self.name + "__" + part, surface, *objects)

    def point(self, part, at):
        self.gun.point(self.name + "__" + part, at)


def tube(y0, y1, z, outer, inner, n=32):
    """An open tube along the sight line from (y0, radius pairs) lists: outer skin and inner skin."""
    profile = [(y - y0, r) for y, r in outer] + [(y - y0, r) for y, r in reversed(inner)]
    profile.append(profile[0])
    rings = [[(r * math.cos(math.tau * i / n), y0 + d, z + r * math.sin(math.tau * i / n)) for i in range(n)] for d, r in profile]
    return loft(rings, caps=False)


def lining(y0, y1, z, r0, r1, n=32):
    """The matt black inside a scope, facing inwards."""
    return tube(y0, y1, z, [(y0, r0 + 0.0004), (y1, r1 + 0.0004)], [(y0, r0), (y1, r1)], n)


def holo(g):
    H = 0.034
    g.add("body", "anod", clamp(-0.040, 0.030, 0.008, 0.0140))
    g.add("body", "anod", bevel(prism([(-0.052, 0.006), (0.040, 0.006), (0.040, 0.012), (0.026, 0.0155), (-0.018, 0.0155), (-0.024, 0.0185), (-0.052, 0.0185)], 0.0205), 0.0016, 2))
    # The battery box across the back.
    g.add("body", "paint_black", bevel(rod((-0.0235, -0.043, 0.0150), (0.0235, -0.043, 0.0150), 0.0092, n=20), 0.0012, 2))
    g.add("body", "steel_grey", screw((0.0236, -0.043, 0.0150), (1, 0, 0), 0.0055, 0.0008, "slot"))
    # The hood round the window: two walls and a roof, open front and back.
    for s in (-1, 1):
        g.add("body", "anod", bevel(prism([(-0.006, 0.014), (0.036, 0.014), (0.030, H + 0.0175), (0.002, H + 0.0175)], 0.0018, s * 0.0207), 0.0008, 1))
        g.add("body", "steel_grey", screw((s * 0.0226, 0.016, 0.022), (s, 0, 0), 0.0030, 0.0007, "hex"))
    g.add("body", "anod", bevel(box((0, 0.016, H + 0.0188), (0.0448, 0.0300, 0.0034)), 0.0014, 2))
    g.add("body", "matt", box((0, 0.014, 0.0163), (0.034, 0.014, 0.002)))
    for i, x in enumerate((-0.008, 0.008)):
        g.add("body", "rubber", bevel(box((x, -0.0525, 0.0128), (0.0115, 0.0030, 0.0072)), 0.0009, 2))
    g.add("body", "white_paint", text("HS-552", (-0.0207, -0.012, 0.0095), 0.0046, (-1, 0, 0)))
    g.point("window", (0, 0.016, H))
    g.point("window_size", (0.0384, 0.0320, 0.0))
    g.point("rear", (0, -0.030, H))


def scope2x(g):
    """A short prism sight: a boxy middle, a wide front and a rubber cup at the eye."""
    H, back, front = 0.034, 0.0152, 0.0222
    body = tube(-0.034, 0.034, H, [(-0.034, 0.0188), (-0.022, 0.0196), (-0.014, 0.0184), (0.006, 0.0188), (0.016, 0.0262), (0.033, 0.0262), (0.034, 0.0252)],
        [(-0.034, back), (-0.016, back), (0.012, front), (0.034, front)])
    g.add("body", "anod", bevel(body, 0.0005, 1, 40))
    g.add("body", "matt", lining(-0.0335, 0.0335, H, back - 0.0011, front - 0.0011))
    g.add("body", "rubber", bevel(tube(-0.043, -0.033, H, [(-0.043, 0.0186), (-0.033, 0.0194)], [(-0.043, back), (-0.033, back)]), 0.0012, 2))
    # The prism housing: flat cheeks below and a saddle on top with the dials.
    for s in (-1, 1):
        g.add("body", "anod", bevel(prism([(-0.022, H - 0.022), (0.010, H - 0.022), (0.016, H + 0.006), (-0.014, H + 0.012)], 0.0038, s * 0.0195), 0.0016, 2))
        g.add("body", "steel_grey", screw((s * 0.0234, -0.006, H - 0.008), (s, 0, 0), 0.0028, 0.0007, "hex"))
    g.add("body", "anod", bevel(prism([(-0.020, H + 0.017), (0.006, H + 0.017), (0.002, H + 0.0245), (-0.018, H + 0.0245)], 0.0085), 0.0015, 2))
    g.add("body", "paint_black", knob((0.0085, -0.008, H + 0.0195), (0.0170, -0.008, H + 0.0195), 0.0062, 14))
    g.add("body", "paint_black", knob((0, -0.008, H + 0.024), (0, -0.008, H + 0.031), 0.0066, 14))
    g.add("body", "anod", bevel(prism([(-0.028, 0.006), (0.026, 0.006), (0.022, H - 0.018), (-0.024, H - 0.018)], 0.0105), 0.0012, 2))
    g.add("body", "anod", clamp(-0.030, 0.028, 0.009, 0.0135))
    g.add("body", "white_paint", text("2X  KE", (-0.0238, -0.006, H - 0.002), 0.0046, (-1, 0, 0)))
    g.point("window", (0, -0.034, H))
    g.point("window_size", (back * 2.0, back * 2.0, 1.0))
    g.point("rear", (0, -0.043, H))


def scope3x(g):
    """A longer round tube with a bell at the front and capped dials."""
    H, back, front = 0.037, 0.0148, 0.0252
    body = tube(-0.036, 0.046, H, [(-0.036, 0.0180), (-0.020, 0.0188), (-0.014, 0.0172), (0.008, 0.0176), (0.028, 0.0290), (0.045, 0.0292), (0.046, 0.0282)],
        [(-0.036, back), (-0.010, back), (0.028, front), (0.046, front)])
    g.add("body", "anod", bevel(body, 0.0005, 1, 40))
    g.add("body", "matt", lining(-0.0355, 0.0455, H, back - 0.0011, front - 0.0011))
    g.add("body", "rubber_ribs", bevel(tube(-0.044, -0.035, H, [(-0.044, 0.0188), (-0.035, 0.0192)], [(-0.044, back), (-0.035, back)]), 0.0010, 2))
    g.add("body", "steel_grey", bevel(tube(0.040, 0.047, H, [(0.040, 0.0300), (0.047, 0.0300)], [(0.040, 0.0285), (0.047, 0.0285)]), 0.0004, 1))
    for way in ((0, 0, 1), (1, 0, 0)):
        w, c = Vector(way), Vector((0, -0.002, H))
        g.add("body", "anod", bevel(rod(c + w * 0.015, c + w * 0.0225, 0.0092, n=20), 0.0006, 1))
        g.add("body", "paint_black", knob(c + w * 0.0223, c + w * 0.0300, 0.0080, 14))
        g.add("body", "steel_grey", screw(c + w * 0.0298, way, 0.0032, 0.0005, "slot"))
    for y in (-0.024, 0.014):
        g.add("body", "anod", bevel(box((0, y, (H - 0.020) / 2 + 0.006), (0.018, 0.012, H - 0.020)), 0.0012, 1))
    g.add("body", "anod", clamp(-0.032, 0.026, 0.009, 0.0135))
    g.add("body", "white_paint", text("3X30", (-0.0190, -0.024, H), 0.0046, (-1, 0, 0)))
    g.point("window", (0, -0.035, H))
    g.point("window_size", (back * 2.0, back * 2.0, 1.0))
    g.point("rear", (0, -0.044, H))


def _muzzle_body(g, profile, surface="anod"):
    obj = lathe((0, -0.006, 0), (0, 1, 0), [(y + 0.006, r) for y, r in profile], 30)
    return obj


def brake(g):
    """Fat, with three wide windows in each side that throw the gas out."""
    body = lathe((0, -0.008, 0), (0, 1, 0), [(0, 0.0095), (0.008, 0.0118), (0.010, 0.0138), (0.056, 0.0138), (0.060, 0.0122), (0.060, 0.0058), (0.040, 0.0052)], 30)
    for i in range(3):
        cut(body, box((0, 0.010 + i * 0.014, 0.0), (0.040, 0.0072, 0.0130)))
    g.add("body", "steel", bevel(body, 0.0006, 1, 40))
    g.add("body", "matt", rod((0, 0.004, 0), (0, 0.044, 0), 0.0052, n=16))
    g.add("body", "steel_grey", knob((0, -0.006, 0), (0, 0.003, 0), 0.0126, 24, 0.0008))
    g.point("tip", (0, 0.052, 0))


def compensator(g):
    """Ports cut in the top, to push the muzzle down and keep it from wandering."""
    body = lathe((0, -0.008, 0), (0, 1, 0), [(0, 0.0095), (0.008, 0.0122), (0.058, 0.0122), (0.066, 0.0108), (0.066, 0.0058), (0.048, 0.0052)], 30)
    for i in range(4):
        cut(body, box((0, 0.012 + i * 0.0105, 0.0100), (0.0110, 0.0048, 0.0140)))
    cut(body, box((0, 0.028, 0.008), (0.040, 0.003, 0.004)), box((0, 0.040, 0.008), (0.040, 0.003, 0.004)))
    g.add("body", "steel_grey", bevel(body, 0.0006, 1, 40))
    g.add("body", "matt", rod((0, 0.006, 0), (0, 0.050, 0), 0.0050, n=16))
    g.add("body", "paint_black", knob((0, -0.006, 0), (0, 0.003, 0), 0.0130, 8, 0.0012))
    g.point("tip", (0, 0.058, 0))


def flash_hider_(g):
    """A slim cage of long slits."""
    body = lathe((0, -0.008, 0), (0, 1, 0), [(0, 0.0095), (0.010, 0.0100), (0.016, 0.0112), (0.062, 0.0112), (0.066, 0.0100), (0.066, 0.0062), (0.018, 0.0056)], 30)
    for i in range(3):
        slit = box((0, 0.046, 0), (0.040, 0.030, 0.0030))
        turn(slit, i * 60.0, "Y", (0, 0.046, 0))
        cut(body, slit)
    g.add("body", "steel", bevel(body, 0.0005, 1, 40))
    g.add("body", "matt", rod((0, 0.020, 0), (0, 0.022, 0), 0.0058, n=16))
    g.add("body", "steel_grey", knob((0, -0.006, 0), (0, 0.004, 0), 0.0118, 20, 0.0008))
    g.point("tip", (0, 0.058, 0))


def choke(g):
    """A short knurled sleeve that screws on a shotgun's mouth."""
    body = lathe((0, -0.012, 0), (0, 1, 0), [(0, 0.0128), (0.004, 0.0142), (0.040, 0.0142), (0.050, 0.0130), (0.050, 0.0094), (0.030, 0.0092)], 32)
    g.add("body", "steel", bevel(body, 0.0005, 1, 40))
    g.add("body", "steel_grey", knob((0, 0.018, 0), (0, 0.034, 0), 0.0154, 30, 0.0010))
    g.add("body", "matt", rod((0, 0.008, 0), (0, 0.010, 0), 0.0093, n=18))
    g.point("tip", (0, 0.038, 0))


def slant_grip(g):
    """A wedge the palm cups from below, its front face sloped for the thumb to push against."""
    g.add("body", "anod", bevel(box((0, 0.002, -0.0045), (0.028, 0.098, 0.009)), 0.0015, 2))
    wedge = prism([(-0.044, -0.008), (0.048, -0.008), (0.040, -0.016), (0.000, -0.044), (-0.014, -0.047), (-0.030, -0.030)], 0.0145)
    g.add("body", "polymer_stipple", bevel(wedge, 0.0045, 3, 25))
    for y in (-0.038, 0.040):
        g.add("body", "steel_grey", screw((0.0141, y, -0.0050), (1, 0, 0), 0.0032, 0.0008, "hex"))
    g.point("palm", (0, -0.004, -0.031))


def bipod(g):
    """A clamp under the fore-end and two legs folded back along it. The game swings the legs down."""
    g.add("body", "anod", bevel(box((0, 0, -0.007), (0.030, 0.040, 0.015)), 0.0022, 2))
    g.add("body", "steel_grey", bevel(rod((-0.021, 0, -0.012), (0.021, 0, -0.012), 0.0046, n=14), 0.0008, 1))
    for s, part in ((-1, "leg_l"), (1, "leg_r")):
        x = s * 0.0215
        g.add(part, "paint_black", bevel(rod((x, 0.008, -0.012), (x, -0.120, -0.012), 0.0062, n=14), 0.0008, 1))
        g.add(part, "steel", rod((x, -0.115, -0.012), (x, -0.178, -0.012), 0.0046, n=12))
        g.add(part, "rubber", bevel(rod((x, -0.174, -0.012), (x, -0.194, -0.012), 0.0078, n=14), 0.0016, 2))
        g.add(part, "steel_grey", knob((x, -0.062, -0.012), (x, -0.048, -0.012), 0.0078, 14))
        g.add(part, "anod", bevel(box((x, 0.0, -0.012), (0.009, 0.018, 0.014)), 0.0016, 2))
    g.point("pivot", (0, 0.0, -0.012))


def laser(g):
    """A flat aiming box with two windows at the front."""
    g.add("body", "anod", clamp(-0.026, 0.026, 0.005, 0.0120))
    g.add("body", "polymer_tan", bevel(box((0, 0.002, 0.0160), (0.038, 0.078, 0.022)), 0.0042, 3))
    for x in (-0.0085, 0.0085):
        g.add("body", "anod", bevel(tube(0.040, 0.047, 0.0165, [(0.040, 0.0078), (0.047, 0.0074)], [(0.040, 0.0050), (0.047, 0.0050)], 20), 0.0004, 1))
    g.add("body", "glass", lathe((-0.0085, 0.043, 0.0165), (-0.0085, 0.045, 0.0165), [(0, 0), (0.0008, 0.0035), (0.001, 0.0050)], 18))
    g.add("body", "red_paint", rod((0.0085, 0.041, 0.0165), (0.0085, 0.044, 0.0165), 0.0050, n=16))
    g.add("body", "rubber", bevel(box((0, -0.014, 0.0285), (0.018, 0.022, 0.0040)), 0.0014, 2))
    g.add("body", "paint_black", knob((0.019, -0.022, 0.016), (0.026, -0.022, 0.016), 0.0072, 14))
    g.add("body", "steel_grey", screw((-0.0192, 0.018, 0.016), (-1, 0, 0), 0.0036, 0.0008, "hex"))
    g.add("body", "white_paint", text("LA-15", (-0.0192, -0.010, 0.016), 0.0056, (-1, 0, 0)))
    g.point("emit", (-0.0085, 0.048, 0.0165))


def lamp(g):
    """A weapon light: a knurled tube with a wide bezel and a pale lens."""
    H = 0.017
    g.add("body", "anod", clamp(-0.020, 0.018, 0.006, 0.0120))
    g.add("body", "anod", bevel(lathe((0, -0.058, H), (0, 1, H), [(0, 0.0105), (0.006, 0.0118), (0.062, 0.0118), (0.070, 0.0152), (0.102, 0.0158), (0.102, 0.0132), (0.094, 0.0128)], 30), 0.0006, 1, 40))
    g.add("body", "anod", knob((0, -0.046, H), (0, -0.018, H), 0.0128, 22, 0.0009))
    g.add("body", "rubber", bevel(rod((0, -0.070, H), (0, -0.056, H), 0.0092, n=18), 0.0022, 2))
    g.add("body", "white_paint", lathe((0, 0.0365, H), (0, 0.0385, H), [(0, 0), (0.0004, 0.0060), (0.0012, 0.0130)], 26))
    g.add("body", "glass", rod((0, 0.0386, H), (0, 0.0396, H), 0.0040, n=14))
    g.point("emit", (0, 0.046, H))


def light_stock(g):
    """An open stock of two tubes and a butt plate, drawn 0.25 long and stretched to the gun's own."""
    g.add("body", "anod", bevel(box((0, -0.006, -0.018), (0.028, 0.018, 0.050)), 0.0030, 2))
    g.add("body", "anod", bevel(rod((0, -0.004, -0.004), (0, -0.236, -0.004), 0.0125, n=20), 0.0006, 1))
    g.add("body", "steel_grey", bevel(rod((0, -0.006, -0.036), (0, -0.230, -0.096), 0.0068, n=14), 0.0008, 1))
    g.add("body", "polymer", bevel(prism([(-0.180, 0.012), (-0.082, 0.012), (-0.092, -0.014), (-0.180, -0.014)], 0.0150), 0.0042, 3))
    g.add("body", "polymer", bevel(prism([(-0.232, 0.014), (-0.210, 0.014), (-0.222, -0.106), (-0.240, -0.102)], 0.0160), 0.0045, 3))
    g.add("body", "rubber_ribs", bevel(prism([(-0.250, 0.014), (-0.234, 0.014), (-0.240, -0.104), (-0.252, -0.098)], 0.0164), 0.0035, 2))
    g.add("body", "steel_grey", pins([(-0.006, -0.030), (-0.226, -0.090)], 0.0152, 0.0034))


def cheek_pad(g):
    """A padded saddle strapped over the top of a stock. Origin on the stock's top, at the middle."""
    pad = prism([(-0.052, -0.002), (0.052, -0.002), (0.046, 0.0125), (0.020, 0.0165), (-0.030, 0.0165), (-0.050, 0.0110)], 0.0185)
    g.add("body", "cloth", bevel(pad, 0.0075, 3, 25))
    for y in (-0.030, 0.028):
        for s in (-1, 1):
            g.add("body", "rubber", bevel(box((s * 0.0188, y, -0.014), (0.0032, 0.016, 0.032)), 0.0012, 1))
        g.add("body", "rubber", bevel(box((0, y, 0.0150), (0.0400, 0.014, 0.0040)), 0.0014, 1))
    g.add("body", "steel_grey", bevel(box((-0.0212, 0.028, -0.014), (0.0030, 0.012, 0.010)), 0.0008, 1))


EXTRAS = {"holo": holo, "scope2x": scope2x, "scope3x": scope3x, "brake": brake, "compensator": compensator, "flash_hider": flash_hider_,
    "choke": choke, "slant_grip": slant_grip, "bipod": bipod, "laser": laser, "lamp": lamp, "light_stock": light_stock, "cheek_pad": cheek_pad}

if __name__ == "__main__":
    sheet = Gun("extras")
    wanted = [a for a in kit.ARGS if a in EXTRAS] or list(EXTRAS)
    for index, name in enumerate(wanted):
        EXTRAS[name](Sheet(sheet, name))
        if option("--preview"):
            # Side by side in rows, or the quick pictures show a heap.
            for part, objects in sheet.parts.items():
                if part.startswith(name + "__"):
                    for obj in objects:
                        move(obj, (0.0, (index % 4) * 0.19, -(index // 4) * 0.15))
    sheet.finish(2048)
