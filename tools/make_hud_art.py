#!/usr/bin/env python3
"""Paints the on-screen display: an atlas of brass, wood and icon pieces, the
parchment sheet, the ink that goes on the sea chart, and the title logo.
Run from the project root:  python3 tools/make_hud_art.py
Shapes are signed distance functions, cel shaded with an ink line. One unit is
one pixel at 1280x720; everything is painted at twice that."""
import math, os
import numpy as np
from PIL import Image, ImageDraw, ImageFont

K = 2
OUT = "art/hud/"
INK = (18, 15, 14)
BRASS, BRASS_HI, BRASS_LO = (212, 166, 84), (252, 224, 150), (142, 98, 44)
STEEL, STEEL_HI, STEEL_LO = (112, 120, 134), (178, 188, 200), (66, 72, 86)
WOOD, WOOD_HI, WOOD_LO = (140, 94, 56), (186, 134, 84), (92, 58, 36)
PARCH = (240, 226, 192)
BLOOD = (196, 44, 36)
TEAL = (118, 255, 218)
SEPIA = (84, 55, 32)


# ---------------------------------------------------------------- shapes
def circ(cx, cy, r): return lambda x, y: np.hypot(x - cx, y - cy) - r
def off(f, r): return lambda x, y: f(x, y) - r
def shift(f, dx, dy): return lambda x, y: f(x - dx, y - dy)
def U(*fs): return lambda x, y: np.minimum.reduce([f(x, y) for f in fs])
def I(*fs): return lambda x, y: np.maximum.reduce([f(x, y) for f in fs])
def S(a, b): return lambda x, y: np.maximum(a(x, y), -b(x, y))
def ring(cx, cy, r, w): return lambda x, y: np.abs(np.hypot(x - cx, y - cy) - r) - w


def rot(f, a, cx=0.0, cy=0.0):
    c, s = math.cos(a), math.sin(a)
    return lambda x, y: f(cx + (x - cx) * c + (y - cy) * s, cy - (x - cx) * s + (y - cy) * c)


def box(cx, cy, hw, hh, r=0.0):
    def f(x, y):
        qx, qy = np.abs(x - cx) - hw + r, np.abs(y - cy) - hh + r
        return np.hypot(np.maximum(qx, 0), np.maximum(qy, 0)) + np.minimum(np.maximum(qx, qy), 0) - r
    return f


def seg(a, b, r0, r1=None):
    r1 = r0 if r1 is None else r1
    def f(x, y):
        bx, by = b[0] - a[0], b[1] - a[1]
        t = np.clip(((x - a[0]) * bx + (y - a[1]) * by) / max(bx * bx + by * by, 1e-6), 0, 1)
        return np.hypot(x - a[0] - bx * t, y - a[1] - by * t) - (r0 + (r1 - r0) * t)
    return f


def path(pts, r):
    rs = r if isinstance(r, (list, tuple)) else [r] * len(pts)
    return U(*[seg(pts[i], pts[i + 1], rs[i], rs[i + 1]) for i in range(len(pts) - 1)])


def curve(pts, n=10):
    """Catmull-Rom through the points."""
    p = [pts[0]] + list(pts) + [pts[-1]]
    out = []
    for i in range(1, len(p) - 2):
        for k in range(n):
            t = k / n
            out.append(tuple(0.5 * (2 * p[i][j] + (p[i + 1][j] - p[i - 1][j]) * t + (2 * p[i - 1][j] - 5 * p[i][j] + 4 * p[i + 1][j] - p[i + 2][j]) * t * t
                + (3 * p[i][j] - p[i - 1][j] - 3 * p[i + 1][j] + p[i + 2][j]) * t ** 3) for j in (0, 1)))
    return out + [tuple(pts[-1])]


def poly(pts):
    def f(x, y):
        d = np.full(np.shape(x), 1e9)
        s = np.ones(np.shape(x))
        n = len(pts)
        for i in range(n):
            ax, ay = pts[i]
            bx, by = pts[i - 1]
            ex, ey = bx - ax, by - ay
            wx, wy = x - ax, y - ay
            t = np.clip((wx * ex + wy * ey) / max(ex * ex + ey * ey, 1e-9), 0, 1)
            d = np.minimum(d, (wx - ex * t) ** 2 + (wy - ey * t) ** 2)
            c1, c2, c3 = y >= ay, y < by, ex * wy > ey * wx
            s = np.where((c1 & c2 & c3) | (~c1 & ~c2 & ~c3), -s, s)
        return s * np.sqrt(d)
    return f


def arc(cx, cy, r, a0, a1, w):
    return path([(cx + r * math.cos(a0 + (a1 - a0) * i / 24), cy + r * math.sin(a0 + (a1 - a0) * i / 24)) for i in range(25)], w)


# ---------------------------------------------------------------- canvas
class Pic:
    def __init__(self, w, h, k=K):
        self.w, self.h, self.k = w, h, k
        self.y, self.x = np.mgrid[0:int(h * k), 0:int(w * k)].astype(float)
        self.x = (self.x + 0.5) / k
        self.y = (self.y + 0.5) / k
        self.c = np.zeros(self.x.shape + (3,))
        self.a = np.zeros(self.x.shape)

    def over(self, m, col):
        m = np.clip(m, 0, 1)
        col = np.asarray(col, float)
        if col.ndim == 1:
            col = np.broadcast_to(col, self.c.shape)
        out = m + self.a * (1 - m)
        safe = np.maximum(out, 1e-6)[..., None]
        self.c = (col * m[..., None] + self.c * (self.a * (1 - m))[..., None]) / safe
        self.a = out

    def m(self, f, soft=0.0):
        d = f(self.x, self.y)
        return np.clip(0.5 - d * self.k, 0, 1) if soft <= 0 else np.clip(0.5 - d / soft, 0, 1)

    def fill(self, f, col, a=1.0, soft=0.0):
        self.over(self.m(f, soft) * a, col)

    def cel(self, f, base, hi, lo, ink=1.5, lit=1.6, dim=2.0):
        """Flat colour with a lit edge up left, a shaded edge down right and an ink line."""
        if ink > 0:
            self.fill(off(f, ink), INK)
        m = self.m(f)
        self.over(m, base)
        self.over(m * (1 - self.m(shift(f, -dim * 0.8, -dim))), lo)
        self.over(m * (1 - self.m(shift(f, lit * 0.7, lit))), hi)

    def glow(self, f, col, reach, a):
        d = np.maximum(f(self.x, self.y), 0)
        self.over(np.exp(-(d / reach) ** 2 * 3) * a, col)

    def text(self, s, cx, cy, size, col, font="fonts/PirataOne-Regular.ttf", a=1.0, turn=0.0):
        im = Image.new("L", (self.x.shape[1], self.x.shape[0]), 0)
        ft = ImageFont.truetype(font, int(size * self.k))
        ImageDraw.Draw(im).text((cx * self.k, cy * self.k), s, 255, font=ft, anchor="mm")
        if turn:
            im = im.rotate(turn, center=(cx * self.k, cy * self.k), resample=Image.BICUBIC)
        self.over(np.asarray(im) / 255.0 * a, col)

    def img(self):
        return Image.fromarray(np.dstack([np.clip(self.c, 0, 255), self.a * 255]).round().astype(np.uint8), "RGBA")


def noise(h, w, fy, fx, seed, power=1.0):
    """Tileable smooth noise, 0 to 1. fy, fx: how fast it varies along each axis."""
    r = np.random.default_rng(seed)
    f = np.fft.fft2(r.normal(size=(h, w)))
    ky, kx = np.fft.fftfreq(h)[:, None] * h, np.fft.fftfreq(w)[None, :] * w
    d = np.sqrt((ky / fy) ** 2 + (kx / fx) ** 2)
    out = np.real(np.fft.ifft2(f / (1 + d ** (2 + power))))
    return (out - out.min()) / (out.max() - out.min())


# ---------------------------------------------------------------- pieces
P = {}


def piece(name, w, h):
    def deco(fn):
        p = Pic(w, h)
        fn(p)
        P[name] = p
        return fn
    return deco


def wood_grain(p, dark=1.0, seed=3, plank=22):
    h, w = p.x.shape
    g = noise(h, w, 30, 2.2, seed) * 0.6 + noise(h, w, 80, 5, seed + 1) * 0.4
    lines = np.abs(((g * 9.0) % 1.0) - 0.5) * 2
    col = np.empty(p.c.shape)
    base = np.array([40, 30, 23]) * dark
    for i in range(3):
        col[..., i] = base[i] * (0.88 + 0.22 * g) * (1.0 - 0.16 * (lines < 0.22))
    row = np.floor(p.y / plank)
    col *= (0.96 + 0.07 * ((row * 7) % 3) / 2.0)[..., None]
    seam = np.abs((p.y % plank) - 0.6) < 0.6
    col[seam] *= 0.55
    col[np.abs((p.y % plank) - 1.8) < 0.5] *= 1.18
    return col


@piece("plaque", 88, 88)
def _(p):
    # Nine-slice: 22 units of border, a 44 unit tile of dark planking inside.
    body = box(44, 44, 41, 41, 7)
    p.fill(shift(body, 0, 2), (0, 0, 0), 0.35, 7)
    p.fill(off(body, 1.4), INK)
    p.over(p.m(body), wood_grain(p))
    inner = box(44, 44, 35.5, 35.5, 3)
    p.over(p.m(body) * (1 - p.m(inner, 9)) * 0.45, (8, 6, 5))
    band = S(body, box(44, 44, 38.2, 38.2, 4.6))
    p.over(p.m(band), BRASS_LO)
    p.over(p.m(I(band, lambda x, y: x + y - 88)), BRASS)
    p.over(p.m(S(body, box(44.5, 44.9, 40.3, 40.3, 6.3))), BRASS_HI)
    p.fill(ring(44, 44, 1e6, 1), INK)
    p.fill(S(box(44, 44, 38.4, 38.4, 4.6), box(44, 44, 37.4, 37.4, 4)), INK, 0.8)
    for cx in (9.5, 78.5):
        for cy in (9.5, 78.5):
            p.cel(circ(cx, cy, 2.6), BRASS, BRASS_HI, BRASS_LO, 1.0, 1.0, 1.2)


@piece("strip", 80, 40)
def _(p):
    # Nine-slice: a dark ribbon that fades out at both ends, hairlines of brass.
    f = np.clip(np.minimum(p.x, 80 - p.x) / 30.0, 0, 1)
    f = f * f * (3 - 2 * f)
    p.over(f * 0.80 * (np.abs(p.y - 20) < 19), (16, 13, 11))
    for y in (2.0, 38.0):
        p.over(f * np.clip(1.5 - np.abs(p.y - y) * K, 0, 1) * 0.95, BRASS)


@piece("card", 48, 48)
def _(p):
    # Nine-slice: a small dark panel with a thin brass edge.
    b = box(24, 24, 22, 22, 5)
    p.fill(off(b, 1.2), INK, 0.8)
    p.fill(b, (20, 16, 14), 0.86)
    p.fill(S(b, box(24, 24, 20.8, 20.8, 4)), BRASS_LO)
    p.over(p.m(S(b, box(24, 24, 20.8, 20.8, 4))) * (p.x + p.y < 48), BRASS)


@piece("row", 48, 32)
def _(p):
    # Nine-slice: the bar behind the chosen line of a menu.
    b = box(24, 16, 23, 15, 4)
    p.over(p.m(b) * 0.5, BRASS_LO)
    p.over(p.m(b) * np.clip(1 - p.y / 18, 0, 1) * 0.35, BRASS_HI)
    p.fill(S(b, box(24, 16, 21.9, 13.9, 3.2)), BRASS)


@piece("inkrow", 48, 32)
def _(p):
    b = box(24, 16, 23, 15, 4)
    p.over(p.m(b) * 0.20, SEPIA)
    p.fill(S(b, box(24, 16, 21.9, 13.9, 3.2)), SEPIA, 0.55)


@piece("keycap", 32, 32)
def _(p):
    # Nine-slice, 11 units of border: a bone key with an ink edge.
    p.fill(box(16, 16.5, 14.5, 14.5, 5), INK)
    p.fill(box(16, 17, 13, 13, 4), (158, 136, 98))
    p.fill(box(16, 15, 13, 12, 4), (232, 217, 184))
    p.fill(S(box(16, 15, 13, 12, 4), box(16, 16.2, 13, 12, 4)), (255, 248, 226))


@piece("padcap", 32, 32)
def _(p):
    p.fill(box(16, 16.5, 14.5, 14.5, 14.5), INK)
    p.fill(box(16, 17, 13, 13, 13), (120, 84, 38))
    p.fill(box(16, 15.2, 13, 12.2, 12.2), (226, 184, 104))
    p.fill(S(box(16, 15.2, 13, 12.2, 12.2), box(16, 16.6, 13, 12.2, 12.2)), BRASS_HI)


@piece("slot", 52, 52)
def _(p):
    b = box(26, 26, 23, 23, 7)
    p.fill(shift(b, 0, 1.5), (0, 0, 0), 0.4, 6)
    p.cel(b, BRASS, BRASS_HI, BRASS_LO, 1.4, 1.2, 1.4)
    p.fill(box(26, 26, 20, 20, 5), INK)
    p.over(p.m(box(26, 26, 18.8, 18.8, 4.2)), wood_grain(p, 1.5, 9, 13))
    p.over(p.m(box(26, 26, 18.8, 18.8, 4.2)) * np.clip((np.hypot(p.x - 26, p.y - 26) - 12) / 16, 0, 1) * 0.5, (10, 7, 6))


@piece("frame", 40, 28)
def _(p):
    # Nine-slice, 8 units of border: the brass case of a gauge.
    b = box(20, 14, 18, 12, 4)
    p.fill(off(b, 1.2), INK)
    p.cel(b, BRASS, BRASS_HI, BRASS_LO, 0, 1.0, 1.2)
    p.fill(box(20, 14, 15.6, 9.6, 2.2), INK)


@piece("fill", 16, 16)
def _(p):
    # Tinted in game: a lit top edge, a shaded foot. Stretched to any width.
    v = np.where(p.y < 4.5, 1.0, np.where(p.y > 12, 0.62, 0.84)) * 255
    p.over(np.ones_like(p.x), np.dstack([v] * 3))


@piece("white", 8, 8)
def _(p):
    p.over(np.ones_like(p.x), (255, 255, 255))


@piece("rule", 320, 16)
def _(p):
    # A brass rule with a lozenge in the middle, for title cards.
    t = np.clip(1 - np.abs(p.x - 160) / 158, 0, 1)
    p.over(np.clip(0.5 - (np.abs(p.y - 8) - 0.35 - 0.9 * t) * K, 0, 1) * np.clip(t * 3, 0, 1), BRASS)
    for dx, r in ((0, 6.0), (-13, 2.6), (13, 2.6)):
        p.cel(poly([(160 + dx, 8 - r), (160 + dx + r, 8), (160 + dx, 8 + r), (160 + dx - r, 8)]), BRASS, BRASS_HI, BRASS_LO, 1.2, 0.9, 1.0)


@piece("marker", 26, 26)
def _(p):
    # The brass pointer beside the chosen line of a menu: a small dagger of a compass needle.
    f = poly([(24, 13), (9, 7.5), (12, 13), (9, 18.5)])
    p.cel(f, BRASS, BRASS_HI, BRASS_LO, 1.4, 1.2, 1.4)
    p.cel(circ(6.2, 13, 2.8), BLOOD, (240, 120, 96), (120, 22, 20), 1.2, 0.9, 1.0)


@piece("quest", 26, 26)
def _(p):
    f = poly([(13, 2.5), (21.5, 13), (13, 23.5), (4.5, 13)])
    p.glow(f, (255, 214, 120), 4.0, 0.35)
    p.cel(f, (246, 190, 70), (255, 240, 180), (176, 112, 30), 1.6, 1.5, 1.8)


# compass ------------------------------------------------------------
R = 74


@piece("dial", 160, 160)
def _(p):
    c = 80
    p.fill(circ(c, c + 3, R + 1), (0, 0, 0), 0.4, 9)
    p.fill(circ(c, c, R + 1.6), INK)
    rad = np.hypot(p.x - c, p.y - c)
    lit = -((p.x - c) * 0.55 + (p.y - c) * 0.83) / np.maximum(rad, 1)
    col = np.where((lit > 0.62)[..., None], BRASS_HI, np.where((lit > -0.35)[..., None], BRASS, BRASS_LO))
    p.over(p.m(circ(c, c, R)), col)
    col2 = np.where((lit > 0.2)[..., None], BRASS_LO, np.where((lit > -0.7)[..., None], BRASS, BRASS_HI))
    p.over(p.m(circ(c, c, R - 5)), col2)
    p.fill(circ(c, c, R - 8.5), INK)
    p.fill(circ(c, c, R - 10), (24, 32, 38))
    p.over(p.m(circ(c, c, R - 10)) * np.clip((rad - 26) / 44, 0, 1) * 0.55, (9, 12, 15))
    for k in range(4):
        a = math.pi / 4 + k * math.pi / 2
        p.cel(circ(c + math.cos(a) * (R - 3.4), c + math.sin(a) * (R - 3.4), 1.9), BRASS, BRASS_HI, BRASS_LO, 0.8, 0.8, 1.0)


@piece("card_rose", 132, 132)
def _(p):
    c = 66
    for k in range(32):
        a = k * math.pi / 16
        l = 7 if k % 8 == 0 else (5.5 if k % 4 == 0 else 3)
        r1 = 63
        p.fill(seg((c + math.sin(a) * r1, c - math.cos(a) * r1), (c + math.sin(a) * (r1 - l), c - math.cos(a) * (r1 - l)), 0.9 if k % 4 == 0 else 0.5), BRASS, 0.95 if k % 4 == 0 else 0.55)
    for k in (1, 3, 5, 7, 0, 2, 4, 6):
        a = k * math.pi / 4
        L, w = (34, 6.5) if k % 2 == 0 else (22, 5)
        tip = (c + math.sin(a) * L, c - math.cos(a) * L)
        for s, colr in ((-1, (118, 100, 66)), (1, (62, 58, 50))):
            b = a + s * math.pi / 4
            p.fill(poly([tip, (c + math.sin(b) * w, c - math.cos(b) * w), (c, c)]), colr, 0.62)
    for s, k in (("N", 0), ("E", 1), ("S", 2), ("W", 3)):
        a = k * math.pi / 2
        p.text(s, c + math.sin(a) * 46.5, c - math.cos(a) * 46.5, 17 if k == 0 else 13, (240, 92, 70) if k == 0 else (216, 190, 138), "fonts/AlegreyaSansSC-ExtraBold.ttf", 1.0, -k * 90)


@piece("nogo", 132, 132)
def _(p):
    # Up is where the wind comes from. Red: you cannot sail there. Green: fastest.
    c = 66
    rad = np.hypot(p.x - c, p.y - c)
    ang = np.degrees(np.abs(np.arctan2(p.x - c, -(p.y - c))))
    face = p.m(circ(c, c, 64))
    wedge = np.clip((52 - ang) * rad * 0.03, 0, 1)
    p.over(face * wedge * (0.18 + 0.34 * np.clip(rad / 64, 0, 1)), (226, 52, 38))
    stripe = ((p.x - p.y) % 9.0) < 1.6
    p.over(face * wedge * stripe * 0.22, (255, 150, 120))
    for s in (-1, 1):
        e = math.radians(52) * s
        p.fill(seg((c + math.sin(e) * 14, c - math.cos(e) * 14), (c + math.sin(e) * 63, c - math.cos(e) * 63), 0.7), (246, 96, 74), 0.8)
        g = arc(c, c, 60, -math.pi / 2 + s * math.radians(84), -math.pi / 2 + s * math.radians(128), 3.0)
        p.glow(g, (100, 230, 120), 5.0, 0.35)
        p.cel(g, (104, 206, 104), (196, 250, 170), (46, 138, 66), 1.2, 1.0, 1.2)


@piece("windarrow", 44, 40)
def _(p):
    # Rides outside the rim and points the way the wind blows (down in the picture).
    f = poly([(22, 37), (8, 20), (16.5, 22), (15, 4), (22, 9), (29, 4), (27.5, 22), (36, 20)])
    p.cel(f, (226, 238, 244), (255, 255, 255), (142, 172, 190), 1.7, 1.4, 1.8)


@piece("boat_top", 28, 52)
def _(p):
    hull = poly(curve([(14, 2.5), (21, 13), (24, 26), (22.5, 40), (19, 48), (9, 48), (5.5, 40), (4, 26), (7, 13), (14, 2.5)], 6)[:-1])
    p.cel(hull, (206, 150, 84), (250, 208, 134), (134, 86, 42), 1.7, 1.6, 2.0)
    p.fill(off(hull, -4), (106, 70, 42))
    p.fill(I(off(hull, -4), lambda x, y: np.abs((x + 1) % 5 - 2.5) - 0.35), (70, 45, 28), 0.8)
    p.cel(path(curve([(2.5, 22), (8, 17), (14, 15.4), (20, 17), (25.5, 22)], 6), 2.1), (246, 238, 214), (255, 255, 250), (190, 176, 146), 1.3, 0.8, 1.2)
    p.cel(circ(14, 23, 2), WOOD, WOOD_HI, WOOD_LO, 1, 0.8, 0.8)


@piece("you", 26, 30)
def _(p):
    p.cel(poly([(13, 2), (23.5, 26), (13, 20.5), (2.5, 26)]), (246, 236, 206), (255, 255, 250), (176, 156, 112), 1.7, 1.5, 2.0)


# icons --------------------------------------------------------------
@piece("coin", 34, 34)
def _(p):
    p.cel(circ(17, 17, 13), (232, 178, 66), (255, 232, 150), (166, 110, 32), 2.0, 2.2, 2.4)
    p.fill(ring(17, 17, 9.4, 0.9), (156, 104, 30))
    p.text("D", 17.2, 16.6, 17, (140, 90, 24))


@piece("stone_off", 40, 40)
def _(p):
    p.cel(circ(20, 20, 16), BRASS, BRASS_HI, BRASS_LO, 1.8, 1.6, 2.0)
    p.fill(circ(20, 20, 12.4), INK)
    p.fill(circ(20, 21, 11), (36, 33, 32))
    f = poly([(14, 12), (24, 11), (29, 19), (26, 29), (15, 29), (11, 21)])
    p.fill(S(off(f, 0.4), off(f, -0.8)), (92, 84, 74), 0.8)


@piece("stone_on", 40, 40)
def _(p):
    p.glow(circ(20, 20, 12), TEAL, 9, 0.55)
    p.cel(circ(20, 20, 16), BRASS, BRASS_HI, BRASS_LO, 1.8, 1.6, 2.0)
    p.fill(circ(20, 20, 12.4), INK)
    p.fill(circ(20, 20, 11), (24, 70, 66))
    f = poly([(14, 11), (24, 10.4), (29.6, 19), (26, 29.4), (14.6, 29.4), (10.6, 21)])
    p.cel(f, (72, 80, 92), (138, 150, 162), (40, 45, 55), 1.0, 1.6, 2.4)
    rune = U(path([(16, 24), (20, 14.5), (24, 24)], 1.0), seg((15.5, 19.5), (24.5, 19.5), 1.0), circ(20, 26.6, 1.1))
    p.glow(rune, TEAL, 3.0, 0.8)
    p.fill(rune, (214, 255, 244))


@piece("bomb", 34, 34)
def _(p):
    p.cel(circ(15, 20, 10.5), (52, 54, 64), (120, 126, 142), (30, 30, 38), 1.8, 2.0, 2.6)
    p.cel(rot(box(21.5, 11.5, 3.2, 2.4, 0.8), 0.7, 21.5, 11.5), STEEL, STEEL_HI, STEEL_LO, 1.3, 0.8, 0.8)
    p.fill(path(curve([(23, 9.5), (26, 6.5), (29, 8)], 5), 2.0), INK)
    p.fill(path(curve([(23, 9.5), (26, 6.5), (29, 8)], 5), 1.0), (206, 176, 120))
    p.glow(circ(29.5, 8.5, 1), (255, 170, 60), 4, 0.8)
    p.fill(circ(29.5, 8.5, 1.7), (255, 236, 160))
    p.fill(circ(11.4, 16, 2.0), (214, 222, 236), 0.9)


@piece("letter", 34, 34)
def _(p):
    g = lambda f: rot(f, 0.55, 17, 17)
    p.cel(g(U(box(17, 20, 7, 10, 4), box(17, 8, 3, 5, 1))), (112, 178, 132), (206, 244, 206), (56, 112, 82), 1.7, 1.8, 2.2)
    p.cel(g(box(17, 20, 3.6, 7, 1)), PARCH, (255, 250, 230), (190, 168, 124), 0.8, 0.8, 1.2)
    p.fill(g(box(17, 18, 3.8, 0.9)), BLOOD)
    p.cel(g(box(17, 2.6, 2.6, 2.6, 0.8)), WOOD_HI, (220, 176, 120), WOOD_LO, 1.4, 0.8, 1)


@piece("plank", 34, 34)
def _(p):
    for dy, a in ((4.5, 0.16), (-4.5, -0.12)):
        p.cel(rot(box(17, 17 + dy, 14, 3.9, 0.8), a, 17, 17), WOOD, WOOD_HI, WOOD_LO, 1.6, 1.3, 1.5)
        for sx in (-10.5, 10.5):
            p.fill(rot(circ(17 + sx, 17 + dy, 1.1), a, 17, 17), INK)
        p.fill(rot(seg((10, 17.4 + dy), (22, 16.8 + dy), 0.4), a, 17, 17), WOOD_LO)


@piece("hole", 34, 34)
def _(p):
    p.cel(circ(17, 17, 13), WOOD, WOOD_HI, WOOD_LO, 1.6, 1.4, 1.6)
    pts = []
    for i in range(16):
        r = 10.5 if i % 2 == 0 else 6.4 + (i * 5 % 3)
        pts.append((17 + r * math.cos(i * math.pi / 8), 17 + r * math.sin(i * math.pi / 8)))
    p.fill(poly(pts), INK)
    p.fill(I(poly([(x * 0.8 + 3.4, y * 0.8 + 3.4) for x, y in pts]), lambda x, y: 17.5 + 1.0 * np.sin(x * 0.8) - y), (70, 168, 206))


@piece("drop", 34, 34)
def _(p):
    f = U(circ(17, 21, 8), poly([(17, 4), (24.4, 18), (9.6, 18)]))
    p.cel(f, (84, 178, 214), (206, 242, 252), (38, 112, 154), 1.8, 1.8, 2.4)


@piece("sail_on", 34, 34)
def _(p):
    p.cel(box(17, 6, 13.5, 1.6, 1.4), WOOD, WOOD_HI, WOOD_LO, 1.5, 0.8, 0.8)
    f = poly(curve([(6.5, 9), (27.5, 9)], 2) + curve([(27.5, 9), (30, 19), (26, 29), (17, 26.5), (8, 29), (4, 19), (6.5, 9)], 6)[1:-1])
    p.cel(f, (244, 234, 206), (255, 255, 250), (196, 178, 140), 1.6, 1.4, 2.6)
    p.fill(I(f, lambda x, y: np.abs(x - 17) - 3.2), (186, 62, 46))


@piece("sail_off", 34, 34)
def _(p):
    p.cel(box(17, 6, 13.5, 1.6, 1.4), WOOD, WOOD_HI, WOOD_LO, 1.5, 0.8, 0.8)
    for i in range(4):
        p.cel(U(circ(7.5 + i * 6.3, 10.6, 3.6)), (150, 142, 124), (188, 180, 160), (104, 96, 82), 1.3, 1.0, 1.4)
    p.fill(S(box(17, 20, 11, 9, 3), box(17, 20, 10, 8, 2.4)), (120, 110, 94), 0.55)


@piece("shot_round", 34, 34)
def _(p):
    p.cel(circ(17, 17, 11), (66, 68, 78), (150, 156, 170), (38, 38, 46), 1.8, 2.2, 2.8)
    p.fill(circ(13, 12.6, 2.2), (224, 230, 240))


@piece("shot_chain", 34, 34)
def _(p):
    for i in range(3):
        p.fill(ring(12.6 + i * 4.4, 21.4 - i * 4.4, 2.9, 2.2), INK)
    for i in range(3):
        p.fill(ring(12.6 + i * 4.4, 21.4 - i * 4.4, 2.9, 0.9), STEEL_HI)
    for c in ((8.5, 25.5), (25.5, 8.5)):
        p.cel(circ(c[0], c[1], 6), (84, 96, 116), (178, 194, 214), (48, 54, 68), 1.7, 1.6, 2.0)


@piece("shot_fire", 34, 34)
def _(p):
    f = poly(curve([(17, 2), (23, 9), (27.5, 18), (25, 27), (17, 31), (9, 27), (6.5, 18), (10.5, 13), (12, 17), (17, 2)], 6)[:-1])
    p.cel(f, (240, 118, 40), (255, 204, 92), (190, 62, 24), 1.8, 2.0, 2.4)
    p.cel(circ(17, 22, 6.2), (66, 62, 70), (255, 214, 120), (40, 34, 40), 1.0, 1.4, 1.6)


@piece("i_boomerang", 48, 48)
def _(p):
    f = path(curve([(8, 13), (18, 27), (24, 35), (30, 27), (40, 13)], 6), [3.4] * 6 + [4.2] * 18 + [3.4])
    p.cel(f, (62, 114, 196), (150, 200, 250), (34, 64, 126), 2.0, 1.8, 2.4)
    for x, y, a in ((13.5, 21, 0.95), (34.5, 21, -0.95)):
        p.fill(rot(box(x, y, 4.0, 1.2), a + math.pi / 2, x, y), (246, 214, 120))


@piece("i_grapple", 48, 48)
def _(p):
    p.fill(path(curve([(24, 10), (33, 12), (38, 20), (34, 27), (38, 36)], 6), 2.2), INK)
    p.fill(path(curve([(24, 10), (33, 12), (38, 20), (34, 27), (38, 36)], 6), 1.1), (214, 186, 134))
    p.cel(ring(20, 9.5, 3.4, 1.5), BRASS, BRASS_HI, BRASS_LO, 1.4, 0.8, 0.8)
    p.cel(seg((20, 13), (20, 34), 2.0), STEEL, STEEL_HI, STEEL_LO, 1.6, 1.2, 1.2)
    for s in (-1, 1):
        p.cel(path(curve([(20, 38), (20 + 8 * s, 36), (20 + 12 * s, 28), (20 + 9 * s, 23)], 6), [2.6] * 6 + [2.2] * 7 + [1.8] * 5 + [0.6]), STEEL, STEEL_HI, STEEL_LO, 1.6, 1.2, 1.4)


@piece("i_harpoon", 48, 48)
def _(p):
    p.fill(path(curve([(10, 38), (6, 30), (14, 26), (20, 34), (28, 40), (40, 38)], 6), 2.0), INK)
    p.fill(path(curve([(10, 38), (6, 30), (14, 26), (20, 34), (28, 40), (40, 38)], 6), 1.0), (214, 186, 134))
    p.cel(seg((9, 39), (31, 17), 2.0), WOOD, WOOD_HI, WOOD_LO, 1.6, 1.0, 1.2)
    p.cel(poly([(42, 6), (36, 22), (31.5, 17.6), (25, 13)]), STEEL, (224, 232, 240), STEEL_LO, 1.8, 1.6, 2.0)


@piece("i_broadside", 48, 48)
def _(p):
    for y in (15, 32):
        p.cel(poly([(6, y - 5), (28, y - 3.6), (28, y + 3.6), (6, y + 5)]), (72, 76, 88), (150, 158, 174), (42, 44, 54), 1.7, 1.4, 1.8)
        p.cel(box(28.5, y, 1.8, 5, 0.8), BRASS, BRASS_HI, BRASS_LO, 1.2, 0.8, 0.8)
        p.glow(circ(37, y, 3), (255, 160, 60), 6, 0.7)
        p.cel(circ(37.5, y, 4), (250, 152, 52), (255, 232, 150), (204, 84, 28), 1.4, 1.2, 1.4)


@piece("i_spyglass", 48, 48)
def _(p):
    g = lambda f: rot(f, -0.62, 24, 24)
    p.cel(g(box(12, 24, 6.5, 4, 1)), BRASS, BRASS_HI, BRASS_LO, 1.7, 1.2, 1.4)
    p.cel(g(box(23, 24, 6.5, 5.2, 1)), (128, 72, 42), (186, 118, 72), (80, 42, 26), 1.7, 1.3, 1.6)
    p.cel(g(box(35, 24, 7, 6.6, 1)), BRASS, BRASS_HI, BRASS_LO, 1.7, 1.4, 1.6)
    p.cel(g(box(42.6, 24, 1.8, 7.6, 1)), (170, 224, 246), (240, 252, 255), (92, 156, 190), 1.6, 0.9, 0.9)


@piece("i_conch", 48, 48)
def _(p):
    f = poly(curve([(7, 35), (16, 22), (22, 12), (31, 7), (40, 13), (42, 24), (36, 34), (26, 38), (16, 37), (7, 35)], 6)[:-1])
    p.cel(f, (246, 192, 168), (255, 236, 214), (206, 122, 112), 2.0, 2.0, 2.8)
    p.cel(poly(curve([(16, 34), (24, 25), (34, 22), (39, 25), (34, 32), (25, 35), (16, 34)], 6)[:-1]), (214, 100, 104), (244, 150, 140), (142, 50, 66), 1.1, 0.8, 1.6)
    p.fill(arc(33, 14.5, 4.6, 2.6, 7.4, 1.0), (176, 92, 88))
    for a, b in (((21, 14), (26, 21)), ((17, 21), (22, 26))):
        p.fill(seg(a, b, 0.8), (206, 128, 116))


@piece("i_tonic", 48, 48)
def _(p):
    p.cel(U(circ(24, 29, 11.5), box(24, 14, 4, 8, 1)), (206, 232, 238), (255, 255, 255), (132, 172, 188), 2.0, 1.8, 2.2)
    p.cel(I(circ(24, 29, 9), lambda x, y: 24.5 + 0.9 * np.sin(x * 0.7) - y), (238, 92, 122), (255, 176, 188), (168, 42, 76), 0, 1.4, 2.0)
    p.cel(box(24, 6.8, 5, 3.2, 1), WOOD_HI, (222, 178, 122), WOOD_LO, 1.6, 1.0, 1.2)
    p.fill(circ(20, 24, 2.0), (255, 255, 255), 0.85)
    p.fill(circ(26.5, 31, 1.3), (255, 214, 220), 0.9)


def bowl(p, x, y, k):
    # A wooden bowl of something hot, with a spoon in it and steam coming off.
    at = lambda q: [(x + a * k, y + b * k) for a, b in q]
    p.cel(path(at([(6, -12), (1.5, -1)]), [1.5 * k, 1.1 * k]), STEEL_HI, (246, 250, 255), STEEL, 1.4, 0.7, 0.9)
    p.cel(poly(at(curve([(-14, -1), (-12, 7), (-6, 12), (6, 12), (12, 7), (14, -1)], 6))), WOOD, WOOD_HI, WOOD_LO, 1.9, 1.6, 2.0)
    p.cel(lambda a, b: np.hypot((a - x) / 13.6, (b - y + 1.2 * k) / 4.0) * 4.0 * k - 4.0 * k, (226, 142, 62), (255, 206, 120), (170, 84, 40), 1.5, 0.9, 1.0) if k == 1 else p.cel(lambda a, b: (np.hypot((a - x) / 3.4, (b - y + 1.2 * k)) - 4.0 * k), (226, 142, 62), (255, 206, 120), (170, 84, 40), 1.3, 0.7, 0.8)
    for dx in (-7, -1.5):
        p.fill(path(at(curve([(dx, -6), (dx + 2.2, -9), (dx - 1.6, -12.4), (dx + 1.0, -16)], 6)), 0.95 * k), (255, 255, 255), 0.8)


@piece("i_axe", 48, 48)
def _(p):
    g = lambda f: rot(f, 0.72, 24, 24)
    p.cel(g(path(curve([(24, 45), (25, 30), (24, 5)], 8), 1.9)), WOOD, WOOD_HI, WOOD_LO, 1.7, 0.9, 1.1)
    p.cel(g(poly([(25, 6)] + curve([(25, 6), (33, 3), (41, 1)], 5) + curve([(41, 1), (44, 10), (42, 21)], 7) + curve([(42, 21), (35, 17), (25, 14)], 5))), STEEL_HI, (246, 250, 255), STEEL, 1.8, 1.6, 2.2)
    p.cel(g(poly([(23, 7), (13, 7.5), (8, 13), (14, 12.5), (23, 13)])), STEEL_HI, (246, 250, 255), STEEL, 1.6, 0.9, 1.2)
    p.cel(g(box(24, 10, 2.8, 5.2, 1)), BRASS, BRASS_HI, BRASS_LO, 1.3, 0.8, 0.9)


@piece("i_lance", 48, 48)
def _(p):
    g = lambda f: rot(f, 0.785, 24, 24)
    p.cel(g(seg((24, 50), (24, 13), 1.7)), WOOD, WOOD_HI, WOOD_LO, 1.6, 0.8, 1.0)
    p.cel(g(poly(curve([(24, -7), (28.6, 2), (28.4, 9), (24, 15)], 7) + curve([(24, 15), (19.6, 9), (19.4, 2), (24, -7)], 7))), STEEL_HI, (246, 250, 255), STEEL, 1.8, 1.5, 1.9)
    p.fill(g(seg((24, -3), (24, 12), 0.5)), STEEL)
    p.cel(g(box(24, 16, 2.9, 1.9, 0.8)), BRASS, BRASS_HI, BRASS_LO, 1.3, 0.7, 0.8)
    p.cel(g(poly([(25, 18), (35, 21), (31, 25), (36, 29), (25, 26)])), (206, 52, 40), (246, 120, 96), (140, 28, 26), 1.3, 0.9, 1.1)


@piece("i_gavel", 48, 48)
def _(p):
    g = lambda f: rot(f, 0.72, 24, 24)
    p.cel(g(path(curve([(24, 47), (24.6, 32), (24, 12)], 8), 1.9)), WOOD, WOOD_HI, WOOD_LO, 1.7, 0.9, 1.1)
    p.cel(g(box(24, 9, 13.5, 6.6, 1.4)), (150, 152, 164), (212, 214, 224), (92, 94, 108), 1.9, 1.7, 2.2)
    for x in (9.5, 38.5):
        p.cel(g(box(x, 9, 2.4, 8.4, 1.0)), (150, 152, 164), (212, 214, 224), (92, 94, 108), 1.6, 1.0, 1.4)
    for x in (16.5, 31.5):
        p.cel(g(box(x, 9, 1.5, 7.2, 0.6)), BRASS, BRASS_HI, BRASS_LO, 1.2, 0.7, 0.8)


@piece("i_meal", 48, 48)
def _(p):
    bowl(p, 24, 26, 1)


@piece("meal", 34, 34)
def _(p):
    bowl(p, 17, 19, 0.74)


@piece("anchor", 34, 34)
def _(p):
    p.cel(U(ring(17, 6.5, 2.8, 1.2), seg((17, 9), (17, 28), 1.6), seg((11, 12.5), (23, 12.5), 1.4),
        path(curve([(6, 20), (9, 27), (17, 30), (25, 27), (28, 20)], 6), 1.8), poly([(3.5, 22), (6, 16.5), (10.5, 21)]), poly([(30.5, 22), (28, 16.5), (23.5, 21)])),
        STEEL_HI, (236, 242, 248), STEEL, 1.7, 1.0, 1.2)


# strength: storm iron, storm flags and the four things a smith can better ---
@piece("iron", 34, 34)
def _(p):
    p.glow(poly([(5, 24), (9, 13), (25, 11), (30, 22), (26, 27), (8, 28)]), (120, 240, 255), 5.0, 0.55)
    p.cel(poly([(5, 23), (9, 14), (24, 12), (29, 21), (26, 26.5), (8, 28)]), (74, 88, 104), (150, 172, 190), (40, 48, 60), 1.8, 1.4, 2.0)
    p.fill(poly([(9.6, 14.6), (23.6, 12.8), (26.4, 18), (8.4, 20.2)]), (108, 126, 144))
    p.fill(path(curve([(10, 24.5), (14, 21.4), (17, 24), (20.5, 20.4), (25, 22.6)], 5), 0.9), (150, 246, 255))
    p.fill(path(curve([(13, 17.6), (17, 15.6), (22, 16.4)], 5), 0.6), (190, 250, 255), 0.9)


def flag_shape(x, y, k=1.0):
    return poly([(x, y), (x + 20 * k, y + 1.5 * k), (x + 13.5 * k, y + 6 * k), (x + 20 * k, y + 10.5 * k), (x, y + 12 * k)])


@piece("flag", 34, 34)
def _(p):
    p.cel(seg((8, 4), (8, 31), 1.3), WOOD_HI, (220, 176, 120), WOOD_LO, 1.5, 0.8, 1)
    p.cel(flag_shape(9, 6), (206, 52, 40), (246, 120, 96), (140, 28, 26), 1.6, 1.3, 1.6)
    p.fill(circ(15.2, 12, 2.5), (250, 232, 190))


for name_, base_, hi_, lo_, a_ in (("dang_red", (206, 52, 40), (246, 120, 96), (140, 28, 26), 1.0), ("dang_ok", (236, 214, 162), (255, 246, 214), (180, 148, 92), 1.0), ("dang_off", (70, 62, 58), (92, 82, 76), (46, 40, 38), 0.8)):
    @piece(name_, 18, 18)
    def _(p, b=base_, h=hi_, l=lo_):
        p.cel(seg((3.4, 2), (3.4, 16.4), 0.8), (120, 92, 60), (170, 134, 92), (70, 52, 36), 1.1, 0.4, 0.6)
        p.cel(flag_shape(4, 3, 0.62), b, h, l, 1.2, 0.8, 1.0)


@piece("g_blade", 48, 48)
def _(p):
    g = lambda f: rot(f, 0.72, 24, 24)
    p.cel(g(poly([(21.5, 31), (20.6, 12), (24.5, 2), (28.4, 11), (27, 31)])), STEEL_HI, (246, 250, 255), STEEL, 1.8, 1.6, 2.0)
    p.cel(g(S(ring(24, 36, 7, 1.6), box(17, 36, 4, 12))), BRASS, BRASS_HI, BRASS_LO, 1.4, 0.9, 1.0)
    p.cel(g(box(24, 31.6, 7, 1.7, 1)), BRASS, BRASS_HI, BRASS_LO, 1.4, 0.9, 1.0)
    p.cel(g(box(24, 38, 2.2, 6, 1.6)), WOOD, WOOD_HI, WOOD_LO, 1.4, 0.9, 1.0)


@piece("g_coat", 48, 48)
def _(p):
    body = poly([(15, 8), (33, 8), (43, 18), (38, 25), (34, 21), (35, 42), (13, 42), (14, 21), (10, 25), (5, 18)])
    p.cel(body, (32, 96, 112), (78, 156, 170), (18, 56, 70), 1.9, 1.8, 2.2)
    p.cel(poly([(19, 8), (29, 8), (24, 20)]), PARCH, (255, 252, 236), (196, 176, 134), 1.2, 0.9, 1.2)
    p.fill(seg((24, 20), (24, 41), 0.8), INK, 0.8)
    for y in (25, 31, 37):
        for x in (20.5, 27.5):
            p.cel(circ(x, y, 1.5), BRASS, BRASS_HI, BRASS_LO, 0.8, 0.6, 0.6)


@piece("g_powder", 48, 48)
def _(p):
    horn = path(curve([(9, 14), (14, 27), (26, 35), (39, 33)], 10), [2.2 + 0.18 * i for i in range(31)])
    p.cel(horn, (226, 206, 160), (252, 242, 212), (164, 134, 84), 1.9, 1.7, 2.2)
    p.cel(seg((8, 9.5), (9.4, 15), 2.3, 2.9), BRASS, BRASS_HI, BRASS_LO, 1.5, 0.8, 1.0)
    p.cel(rot(box(39, 33, 2.6, 8.4, 1.4), 0.2, 39, 33), BRASS, BRASS_HI, BRASS_LO, 1.5, 0.9, 1.1)
    p.fill(path(curve([(12, 12), (24, 9), (37, 24)], 8), 0.9), WOOD_LO)


@piece("g_cannon", 48, 48)
def _(p):
    g = lambda f: rot(f, -0.32, 24, 24)
    p.cel(g(seg((9, 24), (41, 24), 7.0, 4.6)), (84, 90, 104), (152, 162, 180), (44, 48, 60), 1.9, 1.8, 2.2)
    for x, r in ((13, 7.6), (25, 6.6), (39.5, 6.0)):
        p.cel(g(box(x, 24, 1.5, r, 0.8)), (108, 116, 132), (170, 180, 198), (58, 62, 76), 1.0, 0.7, 0.9)
    p.cel(circ(20, 36, 6.6), WOOD, WOOD_HI, WOOD_LO, 1.8, 1.2, 1.5)
    p.cel(circ(20, 36, 2.0), BRASS, BRASS_HI, BRASS_LO, 0.9, 0.5, 0.6)


@piece("c_anvil", 28, 28)
def _(p):
    p.cel(U(poly([(3, 9), (25, 8), (25, 13), (18, 15), (17, 19), (21, 23), (7, 23), (11, 19), (10, 15), (4, 12)])), (64, 74, 88), (128, 142, 158), (36, 42, 52), 1.3, 1.1, 1.3)


@piece("c_hunt", 28, 28)
def _(p):
    p.cel(U(circ(14, 18, 5.4), circ(7, 11.6, 2.5), circ(11.4, 7.2, 2.6), circ(17, 7.2, 2.6), circ(21.2, 11.8, 2.5)), (150, 40, 30), (214, 96, 74), (92, 22, 20), 1.2, 0.9, 1.1)


# chart marks: ink on parchment ----------------------------------------
@piece("c_cross", 24, 24)
def _(p):
    f = U(path(curve([(5, 5), (12, 11.4), (19, 18.6)], 5), 2.0), path(curve([(18.6, 4.8), (12.6, 12), (5.4, 19)], 5), 2.0))
    p.fill(off(f, 1.3), (250, 236, 200), 0.8)
    p.fill(f, (186, 40, 30))


@piece("c_wreck", 24, 24)
def _(p):
    f = U(path(curve([(4, 14), (8, 19), (16, 19), (20, 13)], 5), 1.2), seg((11, 18), (9, 5), 0.9), seg((6, 9), (13, 7.6), 0.8), seg((15.5, 18), (18, 9), 0.8))
    p.fill(off(f, 1.2), (250, 236, 200), 0.6)
    p.fill(f, (150, 96, 22))


@piece("c_boat", 28, 28)
def _(p):
    p.cel(poly([(4, 17), (24, 17), (20, 23), (8, 23)]), WOOD, WOOD_HI, WOOD_LO, 1.4, 1, 1)
    p.cel(poly([(14.6, 3), (23, 14.6), (14.6, 14.6)]), (246, 236, 208), (255, 255, 250), (200, 184, 146), 1.3, 1, 1.2)
    p.cel(poly([(12.4, 5), (12.4, 14.6), (6, 14.6)]), (206, 60, 46), (240, 120, 96), (150, 34, 28), 1.3, 1, 1.2)


@piece("c_foe", 28, 28)
def _(p):
    p.cel(U(circ(14, 11.5, 7.5), box(14, 18.5, 4.4, 4, 1.4)), (58, 40, 34), (112, 80, 66), (34, 22, 20), 1.2, 1.2, 1.2)
    for s in (-1, 1):
        p.fill(circ(14 + 3.1 * s, 12, 2.0), (246, 232, 196))
        p.fill(seg((14 + 1.6 * s, 18), (14 + 1.6 * s, 22), 0.6), (246, 232, 196))


@piece("c_whirl", 40, 40)
def _(p):
    pts = [(20 + (3 + 13.5 * t) * math.cos(t * 13.5), 20 + (3 + 13.5 * t) * math.sin(t * 13.5)) for t in [i / 60 for i in range(61)]]
    p.fill(path(pts, [0.6 + 1.1 * min(i, 60 - i) / 30 for i in range(61)]), (58, 96, 128))


@piece("c_serpent", 64, 34)
def _(p):
    ink = (62, 74, 70)
    pts = curve([(4, 26), (9, 14), (17, 12), (22, 25)], 8)
    p.fill(path(pts, 2.6), ink)
    p.fill(path(curve([(27, 26), (32, 13), (40, 13), (44, 26)], 8), 2.8), ink)
    p.fill(path(curve([(49, 27), (50, 14), (52, 7), (57, 7)], 8), 2.6), ink)
    p.fill(poly([(54, 4), (62, 8), (56, 11.5)]), ink)
    p.fill(circ(56.4, 6.6, 0.9), (250, 236, 200))
    for x in (11, 34):
        for k in range(3):
            p.fill(poly([(x + k * 3 - 2, 12.5 - (k % 2)), (x + k * 3 + 1.4, 12.5), (x + k * 3 - 1, 7)]), ink)
    for x in (2, 14, 24, 38, 46):
        p.fill(path(curve([(x, 29.5), (x + 4, 28), (x + 8, 29.5), (x + 12, 28)], 5), 0.6), (72, 112, 132))


@piece("c_ship", 72, 60)
def _(p):
    # A little galleon drawn in sepia, for an empty stretch of the chart.
    k = SEPIA
    p.fill(poly(curve([(8, 40), (14, 50), (52, 51), (62, 36)], 6) + [(56, 38), (52, 42), (18, 43)]), k, 0.75)
    for x, h in ((22, 12), (36, 5), (49, 15)):
        p.fill(seg((x, 42), (x, h), 0.7), k, 0.8)
        for j in range(2):
            y = h + 5 + j * 13
            w = 7.5 + j * 1.5
            if y + 10 < 42:
                f = poly(curve([(x - w, y), (x + w, y), (x + w + 2.5, y + 9.5), (x, y + 8), (x - w + 1, y + 9.5), (x - w, y)], 5)[:-1])
                p.fill(f, (252, 240, 208), 0.6)
                p.fill(S(off(f, 0.5), off(f, -0.5)), k, 0.8)
        p.fill(poly([(x, h), (x + 8, h - 2), (x, h - 4)]), (176, 50, 38), 0.8)
    p.fill(seg((58, 38), (70, 31), 0.7), k, 0.8)
    for y in (53, 56):
        p.fill(path(curve([(4 + (y - 53) * 3, y), (16, y - 1.5), (28, y), (40, y - 1.5), (52, y), (66, y - 1.5)], 6), 0.5), (72, 112, 132), 0.9)


def pack():
    order = sorted(P, key=lambda n: -P[n].h)
    W = 1024
    x = y = row = 0
    at = {}
    for n in order:
        w, h = P[n].x.shape[1], P[n].x.shape[0]
        if x + w + 4 > W:
            x, y, row = 0, y + row + 4, 0
        at[n] = (x + 2, y + 2, w, h)
        x += w + 4
        row = max(row, h)
    H = y + row + 4
    im = Image.new("RGBA", (W, H))
    for n in order:
        im.paste(P[n].img(), at[n][:2])
    im.save(OUT + "atlas.png", optimize=True)
    with open("scripts/hud_atlas.gd", "w") as f:
        f.write("extends RefCounted\n## Where each piece sits in art/hud/atlas.png. Written by tools/make_hud_art.py.\n\nconst R := {\n")
        for n in sorted(at):
            f.write('\t"%s": Rect2(%d, %d, %d, %d),\n' % ((n,) + at[n]))
        f.write("}\n")
    print("atlas", W, H, len(at))


def parchment():
    w, h = 1720, 1300
    n1, n2, n3 = noise(h, w, 5, 6, 1), noise(h, w, 40, 40, 2), noise(h, w, 260, 260, 5, 0.2)
    y, x = np.mgrid[0:h, 0:w].astype(float)
    edge = np.minimum.reduce([x, y, w - 1 - x, h - 1 - y])
    tear = 16 + 12 * (n2 - 0.5) + 26 * np.maximum(n1 - 0.62, 0) + 9 * (noise(h, w, 120, 120, 8) - 0.5)
    a = np.clip((edge - tear) / 1.6, 0, 1)
    base = np.array([238, 219, 176.0])
    col = base * (0.93 + 0.10 * n1 + 0.05 * (n2 - 0.5) + 0.05 * (n3 - 0.5))[..., None]
    burn = np.clip(1 - (edge - tear) / 120, 0, 1) ** 2.2
    col = col * (1 - burn[..., None] * 0.5) + np.array([120, 74, 34.0]) * burn[..., None] * 0.5
    rim = np.clip(1 - (edge - tear) / 7, 0, 1)
    col = col * (1 - rim[..., None] * 0.55) + np.array([70, 42, 22.0]) * rim[..., None] * 0.55
    for cx, cy, r in ((1486, 1040, 82),):
        # Where somebody stood a mug.
        d = np.hypot(x - cx, y - cy) + 5 * (n2 - 0.5)
        mug = np.exp(-((d - r) / 4.5) ** 2) * np.clip(0.25 + 1.2 * n1, 0, 1)
        col *= (1 - 0.09 * mug)[..., None]
    fibre = noise(h, w, 420, 14, 31, 0.0) * 0.5 + noise(h, w, 14, 420, 32, 0.0) * 0.5
    col *= (0.975 + 0.05 * fibre)[..., None]
    for fx in (w / 3, 2 * w / 3):
        col *= (1 - 0.07 * np.exp(-((x - fx) / 2.5) ** 2) + 0.045 * np.exp(-((x - fx - 6) / 4) ** 2))[..., None]
    col *= (1 - 0.07 * np.exp(-((y - h / 2) / 2.5) ** 2) + 0.045 * np.exp(-((y - h / 2 - 6) / 4) ** 2))[..., None]
    im = Image.fromarray(np.dstack([np.clip(col, 0, 255), a * 255]).astype(np.uint8), "RGBA")
    im.save(OUT + "parchment.webp", quality=84, method=6)


def rose():
    """The big compass rose of the chart, in ink and two washes."""
    p = Pic(170, 170)
    c = 85
    for r, w in ((56, 0.7), (52.5, 0.35), (30, 0.4)):
        p.fill(ring(c, c, r, w), SEPIA, 0.85)
    for k in range(64):
        a = k * math.pi / 32
        p.fill(seg((c + math.sin(a) * 52.5, c - math.cos(a) * 52.5), (c + math.sin(a) * (54.5 if k % 2 else 56), c - math.cos(a) * (54.5 if k % 2 else 56)), 0.3), SEPIA, 0.8)
    for lvl, L, w in ((2, 34, 5), (1, 46, 9), (0, 60, 13)):
        for k in range({2: 8, 1: 4, 0: 4}[lvl]):
            a = {2: math.pi / 8 + k * math.pi / 4, 1: math.pi / 4 + k * math.pi / 2, 0: k * math.pi / 2}[lvl]
            tip = (c + math.sin(a) * L, c - math.cos(a) * L)
            for s in (-1, 1):
                b = a + s * math.pi / 4
                f = poly([tip, (c + math.sin(b) * w, c - math.cos(b) * w), (c, c)])
                dark = {0: (150, 44, 34), 1: (62, 92, 108), 2: (120, 86, 48)}[lvl]
                p.fill(f, dark if s > 0 else (246, 230, 190))
                p.fill(S(off(f, 0.35), off(f, -0.35)), SEPIA)
    p.fill(circ(c, c, 4.2), SEPIA)
    p.fill(circ(c, c, 3), BRASS)
    for s, k in (("N", 0), ("E", 1), ("S", 2), ("W", 3)):
        a = k * math.pi / 2
        p.text(s, c + math.sin(a) * 71, c - math.cos(a) * 71, 20 if k == 0 else 15, (150, 44, 34) if k == 0 else SEPIA)
    p.img().save(OUT + "rose.png", optimize=True)


def logo():
    k = 2
    w, h = 890, 230
    p = Pic(w, h, k)
    ft = ImageFont.truetype("fonts/PirataOne-Regular.ttf", 154 * k)
    im = Image.new("L", (w * k, h * k), 0)
    ImageDraw.Draw(im).text((30 * k, 100 * k), "Seaward Trials", 255, font=ft, anchor="lm")
    g = np.asarray(im) / 255.0

    def grow(m, r):
        """Fatten a mask by r pixels."""
        n = int(math.ceil(r))
        out = m.copy()
        for dy in range(-n, n + 1):
            dx = int(math.sqrt(max(r * r - dy * dy, 0)))
            row = np.roll(m, dy, 0)
            acc = row
            for s in range(1, dx + 1):
                acc = np.maximum(acc, np.maximum(np.roll(row, s, 1), np.roll(row, -s, 1)))
            out = np.maximum(out, acc)
        return out

    def blur(m, r):
        ky = np.fft.fftfreq(m.shape[0])[:, None]
        kx = np.fft.fftfreq(m.shape[1])[None, :]
        return np.real(np.fft.ifft2(np.fft.fft2(m) * np.exp(-2 * (math.pi * r) ** 2 * (kx ** 2 + ky ** 2))))

    fat = grow(g, 7)
    p.over(np.clip(blur(np.roll(np.roll(fat, 12, 0), 5, 1), 9), 0, 1) * 0.55, (8, 10, 18))
    drop = fat.copy()
    for i in range(1, 11):
        drop = np.maximum(drop, np.roll(np.roll(fat, i, 0), i // 2, 1))
    p.over(drop, (34, 20, 14))
    side = g.copy()
    for i in range(1, 8):
        side = np.maximum(side, np.roll(np.roll(g, i, 0), i // 2, 1))
    p.over(side, (128, 70, 30))
    t = np.clip((p.y - 40) / 116, 0, 1)
    top, mid, low = np.array([255, 246, 214.0]), np.array([250, 212, 122.0]), np.array([222, 146, 62.0])
    col = np.where((t < 0.5)[..., None], top + (mid - top) * (t * 2)[..., None], mid + (low - mid) * (t * 2 - 1)[..., None])
    cut = 0.52 + 0.035 * np.sin(p.x * 0.06) + 0.02 * np.sin(p.x * 0.151 + 1)
    col = np.where((t > cut)[..., None], col * 0.93, col)
    p.over(g, col)
    hi = g * (1 - np.roll(np.roll(g, 4, 0), 3, 1))
    p.over(np.clip(hi, 0, 1), (255, 255, 244))
    lo = g * (1 - np.roll(np.roll(g, -4, 0), -3, 1))
    p.over(np.clip(lo, 0, 1) * 0.55, (176, 100, 38))
    # A flourish under the words: a rope of brass with a small sail at its end.
    y0 = 192
    pts = curve([(34, y0 + 3), (150, y0 - 4), (350, y0 + 5), (580, y0 - 3), (790, y0 + 2)], 16)
    n = len(pts)
    r = [0.6 + 2.0 * math.sin(math.pi * min(1.0, (i + 2) / n)) ** 0.7 for i in range(n)]
    f = path(pts, r)
    p.fill(shift(off(f, 2.4), 1.5, 3), (8, 10, 18), 0.5, 4)
    p.cel(f, BRASS, BRASS_HI, BRASS_LO, 1.8, 1.0, 1.2)
    cx, cy = 832, y0 + 4
    st = []
    for i in range(16):
        L = 17 if i % 4 == 0 else (10 if i % 2 == 0 else 4.4)
        st.append((cx + L * math.sin(i * math.pi / 8), cy - L * math.cos(i * math.pi / 8)))
    p.fill(shift(off(poly(st), 2.4), 1.5, 3), (8, 10, 18), 0.5, 4)
    p.cel(poly(st), BRASS, BRASS_HI, BRASS_LO, 1.8, 1.4, 1.6)
    p.cel(circ(cx, cy, 3.2), BLOOD, (244, 130, 104), (120, 22, 20), 1.2, 1.0, 1.0)
    p.img().save(OUT + "logo.png", optimize=True)


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    pack()
    parchment()
    rose()
    logo()
