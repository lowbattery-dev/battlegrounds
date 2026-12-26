"""What the three old bolt rifles share: shaped wooden stocks, turned bolt handles, bands, sling fittings."""
import os, sys, math
sys.path.insert(0, os.path.dirname(__file__))
from parts import *


# ---------------------------------------------------------------- the stock

def ring(y, w, top, bottom, ptop=3.2, pbot=2.4, n=32):
    """One cross-cut of a stock: the upper and the lower half can be squarer or rounder."""
    mid, half = (top + bottom) / 2, (top - bottom) / 2
    points = []
    for i in range(n):
        a = math.tau * (i + 0.5) / n
        c, s = math.cos(a), math.sin(a)
        p = ptop if s > 0 else pbot
        points.append((w * math.copysign(abs(c) ** (2 / p), c), y, mid + half * math.copysign(abs(s) ** (2 / p), s)))
    return points


class Stock:
    """A stock or handguard given by rows of (y, half width, top, underside), softly curved between them."""
    def __init__(self, rows, ptop=3.2, pbot=2.4, steps=3, n=32):
        self.rows = smooth_path(rows, steps)
        self.ptop, self.pbot, self.n = ptop, pbot, n

    def at(self, y):
        """(half width, top, underside) at y."""
        for a, b in zip(self.rows, self.rows[1:]):
            if a[0] <= y <= b[0]:
                t = (y - a[0]) / max(b[0] - a[0], 1e-9)
                return tuple(a[i] + (b[i] - a[i]) * t for i in (1, 2, 3))
        end = self.rows[0] if y < self.rows[0][0] else self.rows[-1]
        return tuple(end[1:])

    def side(self, y, z):
        """How far out the wood's surface is at this height."""
        w, top, bottom = self.at(y)
        mid, half = (top + bottom) / 2, (top - bottom) / 2
        t = min(abs(z - mid) / half, 0.999)
        p = self.ptop if z > mid else self.pbot
        return w * (1 - t ** p) ** (1 / p)

    def solid(self):
        return loft([ring(y, w, t, b, self.ptop, self.pbot, self.n) for y, w, t, b in self.rows])

    def band(self, y0, y1, grow=0.0012, top=None, bottom=None):
        """A steel band hugging the wood from y0 to y1; top and bottom override the wood's own."""
        rows = []
        for y in (y0, y1):
            w, t, b = self.at(y)
            rows.append(ring(y, w + grow, (top if top is not None else t) + grow, (bottom if bottom is not None else b) - grow, self.ptop, self.pbot, self.n))
        return bevel(loft(rows), 0.0007, 1)


# ---------------------------------------------------------------- metal

def tube_along(path, radius, n=14, steps=5, squash=1.0):
    """A round bar along a soft curve, its thickness given by radius(t), t from 0 to 1."""
    pts = [Vector(p) for p in smooth_path(path, steps)]
    rings, high = [], None
    for i, p in enumerate(pts):
        along = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
        if high is None:
            high = along.orthogonal().normalized()
        high = (high - along * high.dot(along)).normalized()
        side = high.cross(along)
        r = max(radius(i / (len(pts) - 1)), 0.0002)
        rings.append([tuple(p + (side * math.cos(math.tau * k / n) + high * math.sin(math.tau * k / n) * squash) * r) for k in range(n)])
    return loft(rings)


def ball(centre, way, r, stretch=1.0, n=22):
    """A turned knob: a ball, or an oval one when stretch is over 1, lying along way."""
    c, w = Vector(centre), Vector(way).normalized()
    profile = [(r * stretch * (1 - math.cos(math.pi * i / 10)), r * math.sin(math.pi * i / 10)) for i in range(11)]
    return lathe(c - w * r * stretch, c + w * r * stretch, profile, n)


def wire(path, r=0.0014, steps=5, n=8):
    return sweep(smooth_path(path, steps), round_section(r, n), up=(0, 1, 0))


def ring_round(centre, way, outer, inner, deep=0.0016, n=24):
    """A flat washer standing on a surface: escutcheons, the stock's disc."""
    c, w = Vector(centre), Vector(way).normalized()
    a, b = c - w * 0.001, c + w * deep
    body = lathe(a, b, [(0, outer), (deep + 0.0004, outer), (deep + 0.001, outer - 0.0007), (deep + 0.001, 0)], n)
    if inner > 0:
        cut(body, rod(c - w * 0.01, c + w * 0.01, inner, n=n))
    return body


def lift(g, dz):
    """Raise the whole gun, so that the origin lands on the trigger's face."""
    for part, objects in g.parts.items():
        if part != "round":
            for obj in objects:
                move(obj, (0, 0, dz))
