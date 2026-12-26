"""Shared by the shotguns and launchers: loose-section lofts, panels cut to an outline, engraving and pins."""
import math
from parts import *
from kit import _combine


def keep(obj, *others):
    """Keep only what obj and the others share: a checkered panel cut to its outline."""
    return _combine(obj, others, "INTERSECT")


def slices(rows, n=32, x=0.0):
    """A loft from rows of (y, half width, top, bottom, power): stocks, fore-ends and grips."""
    return loft([oval((x, y, (top + bottom) / 2), half, (top - bottom) / 2, n=n, power=power) for y, half, top, bottom, power in rows])


def swell(rows, grow):
    """The same rows, a little fatter: a panel that lies just proud of the piece."""
    return [(y, half + grow, top + grow, bottom - grow, power) for y, half, top, bottom, power in rows]


def side(outline, x0=0.0, half=0.05):
    """A side outline pushed right through the gun, for cutting panels out."""
    return prism(outline, half, x0)


def line(points, x, r=0.00035, n=6):
    """A thin raised line lying on a side wall, through (y, z) points: engraving, seams, mould lines."""
    return sweep([(x, y, z) for y, z in points], round_section(r, n))


def scroll(y, z, r, turns, x, start=0.0, way=1, grow=0.00035):
    """One engraved curl: a spiral that winds in from radius r."""
    steps = int(turns * 14)
    pts = []
    for i in range(steps + 1):
        t = i / steps
        a = start + way * math.tau * turns * t
        rr = r * (1.0 - 0.78 * t)
        pts.append((y + rr * math.cos(a), z + rr * math.sin(a)))
    return line(pts, x, grow, 5)


def both(half, make):
    """make(x, s) for the left and right walls."""
    return [make(s * half, s) for s in (-1, 1)]


def band(y0, y1, half, top, bottom, power=2.0, n=32, x=0.0):
    """A short band round a tube or a fore-end."""
    return bevel(slices([(y0, half, top, bottom, power), (y1, half, top, bottom, power)], n, x), 0.0006, 2, 40)


def round_band(y0, y1, z, r, x=0.0, n=36, edge=0.0008):
    """A collar round a barrel or a launcher tube."""
    return bevel(rod((x, y0, z), (x, y1, z), r, n=n), edge, 2, 40)


def guard_bow(points, width=0.009, thick=0.0022):
    """A trigger guard through (y, z) points."""
    return bevel(sweep([(0, y, z) for y, z in smooth_path(points, 6)], flat_section(width, thick)), 0.0005, 2)


def shell_holder(g, part, x, y, z, count=2, pitch=0.025):
    """Loops on a leather band holding spare shells upright against the left of a receiver."""
    g.add(part, "cloth", bevel(box((x, y, z - 0.004), (0.0030, count * pitch + 0.008, 0.026)), 0.0012, 2))
    for i in range(count):
        yy = y + (i - (count - 1) / 2) * pitch
        cx = x - 0.0118
        g.add(part, "brass", lathe((cx, yy, z - 0.031), (cx, yy, z + 1), [(0, 0.0108), (0.0012, 0.0112), (0.0022, 0.0102), (0.016, 0.0102)], 18))
        g.add(part, "red_paint", lathe((cx, yy, z - 0.0155), (cx, yy, z + 1), [(0, 0.0101), (0.046, 0.0101), (0.048, 0.0092), (0.047, 0.004), (0.046, 0.0)], 18))
        g.add(part, "cloth", bevel(pipe((cx, yy, z - 0.014), (cx, yy, z + 0.010), 0.0122, 0.0103, n=20, depth=0.023), 0.0006, 1))


def finish(g, size=2048, **about):
    """Gun.finish, but the loose round and the loaded rocket are baked well away from the gun: where they
    sit they are buried in it and come out black. They are put back before the model is written."""
    away = {"round": (0.6, 0.0, 0.0), "projectile": (0.0, 1.2, 0.0)}
    for part, by in away.items():
        for obj in g.parts.get(part, []):
            move(obj, by)
    write = g._export

    def back(whole, about):
        owner = whole.data.attributes["part"].data
        moved = {g.names.index(part): Vector(by) for part, by in away.items() if part in g.names}
        for vertex in whole.data.vertices:
            by = moved.get(owner[vertex.index].value)
            if by is not None:
                vertex.co -= by
        write(whole, about)

    g._export = back
    if option("--preview"):
        # The shape pictures show it loaded.
        for obj in g.parts.get("projectile", []):
            move(obj, (0.0, -1.2, 0.0))
    g.finish(size, **about)


# Stencil paint in yellow, which the kit has no surface for.
SURFACES["yellow_paint"] = dict(SURFACES["white_paint"], base=(0.72, 0.47, 0.035))


def stencil(words, y, angle, radius, height, z=0.0, x=0.0):
    """Painted letters lying on a tube whose axis runs along y at (x, z). angle in degrees: 90 is the top,
    180 the left side, which is the one the player sees."""
    a = math.radians(angle)
    face = (math.cos(a), 0.0, math.sin(a))
    reads = (0, -1, 0) if math.cos(a) < 0 else (0, 1, 0)
    # Flat letters on a curve: stood off far enough that their tops and bottoms do not sink in.
    out = radius + height * height / (7.0 * radius)
    return text(words, (x + face[0] * out, y, z + face[2] * out), height, face, reads, 0.00012)


def strap(path, wide=0.022, thick=0.0026, up=(0, 0, 1)):
    """A webbing sling through (x, y, z) points."""
    return bevel(sweep(smooth_path(path, 6), flat_section(wide, thick), up=up), 0.0008, 1)
