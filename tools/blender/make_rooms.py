# What's behind people's front doors. Fronts face -z; things that go against a wall have their backs at z = 0.
# Slots: 0 wood, 1 dark wood, 2 cloth, 3 other cloth, 4 linen, 5 stone, 6 iron, 7 brass, 8 glaze,
#        9 red, 10 green, 11 bottle, 12 paper, 13 glow, 14 leaf, 15 black.
#   blender -b --python make_rooms.py -- --only rm_bed,rm_table
import os
import sys

sys.path.append(os.path.dirname(os.path.abspath(__file__)))
from make_people import *
from make_beasts import flat, tone
from make_loft import HEAD
from sdfkit import _n

WD, DW, CL, C2, LN, ST, IR, BR, GZ, RD, GN, BT, PP, GL, LF, BK = range(16)
RG = np.random.default_rng(5)


def grain(p):
    return 0.05 * np.sin(p[:, 0] * 31 + p[:, 1] * 23) + 0.04 * np.sin(p[:, 2] * 37 + p[:, 1] * 11)


def bits(m, fs, slot, vox, tris, amount=0.12, base=0.95, seed=3, **kw):
    """A lot of small pieces, each its own shade."""
    m.add(U(*fs), slot, None, vox, tris, tone=clumps(fs, amount, seed, base, grain), **kw)


def b(x, y, z, w, h, d, r=0.008, rot=None):
    """A box by its middle and its whole size."""
    return box((x, y, z), (w / 2, h / 2, d / 2), r, rot)


def legs(w, d, h, t, r=0.008):
    return [b(sx * w, h / 2, sz * d, t, h, t, r) for sx in (-1, 1) for sz in (-1, 1)]


def turned(x, z, y0, y1, r):
    """A leg off a lathe."""
    h = y1 - y0
    return rev((x, y0, z), [(0, 0), (r * 0.9, 0), (r * 0.6, h * 0.10), (r, h * 0.22), (r * 0.62, h * 0.42), (r * 0.72, h * 0.70), (r * 1.05, h * 0.82), (r * 0.9, h), (0, h)], 0.003)


# ------------------------------------------------------------------ sitting and sleeping

def rm_bed():
    """Head at the back. Somebody's tried to make it."""
    m = Model("rm_bed")
    bits(m, [b(0, 0.62, -0.05, 1.16, 1.10, 0.07, 0.02), b(0, 0.36, -2.06, 1.16, 0.60, 0.07, 0.02), b(-0.55, 0.32, -1.05, 0.06, 0.20, 2.0), b(0.55, 0.32, -1.05, 0.06, 0.20, 2.0)], WD, 0.0190, 900)
    bits(m, [ell((sx * 0.55, y, z), 0.062) for sx in (-1, 1) for y, z in ((1.22, -0.05), (0.72, -2.06))] + [b(sx * 0.55, y / 2, z, 0.085, y, 0.085, 0.01) for sx in (-1, 1) for y, z in ((1.18, -0.05), (0.68, -2.06))], DW, 0.0160, 900)
    m.add(b(0, 0.44, -1.05, 1.02, 0.20, 1.94, 0.05), LN, None, 0.0220, 400)
    pil = ell((0, 0.61, -0.34), (0.40, 0.105, 0.225)).plus(lambda p: 0.010 * np.sin(p[:, 0] * 13) * np.sin(p[:, 2] * 15))
    m.add(pil, LN, None, 0.0170, 420, tone=flat(1.06))
    q = b(0, 0.50, -1.30, 1.13, 0.27, 1.44, 0.075).plus(lambda p: -0.016 * np.sin(p[:, 0] * 5.2 + 1) * np.sin(p[:, 2] * 4.1) - 0.010 * np.sin(p[:, 0] * 11 + p[:, 2] * 7))
    m.add(q, CL, None, 0.0190, 900)
    sq = lambda k, w: F(lambda p: np.maximum(np.maximum(np.abs(((p[:, 0] / 0.38 + 40.25 + 0.5 * (np.floor(p[:, 2] / 0.19 + 40) % 2)) % 1.0) - 0.5) * 0.38 - w, np.abs(((p[:, 2] / 0.19 + 40) % 1.0) - 0.5) * 0.19 - w), np.where((np.floor(p[:, 0] / 0.38 + 40.25 + 0.5 * (np.floor(p[:, 2] / 0.19 + 40) % 2)) + np.floor(p[:, 2] / 0.19 + 40)) % 3 == k, -1.0, 1.0)))
    for k, s in enumerate((C2, RD, LN)):
        m.add(both(q.grow(0.007), sq(k, 0.076)), s, None, 0.0150, 1100, tone=lambda p: 0.92 + 0.10 * np.sin(p[:, 0] * 51) * np.sin(p[:, 2] * 51))
    m.add(b(0, 0.635, -0.62, 1.10, 0.05, 0.20, 0.024), LN, None, 0.0170, 240)
    m.bake(reach=0.4, ground=0.0).save()


def rm_bunk():
    """Two up, two down, and one of them always on the wrong one."""
    m = Model("rm_bunk")
    bits(m, [b(sx * 0.50, 0.95, z, 0.085, 1.90, 0.085, 0.012) for sx in (-1, 1) for z in (-0.06, -1.84)], DW, 0.0170, 560)
    r = []
    for y in (0.34, 1.26):
        r += [b(sx * 0.50, y, -0.95, 0.045, 0.16, 1.76) for sx in (-1, 1)] + [b(0, y, z, 0.96, 0.16, 0.045) for z in (-0.06, -1.84)] + [b(0, y + 0.34, -0.06, 0.96, 0.24, 0.035)]
    bits(m, r, WD, 0.0170, 1300)
    bits(m, [cap((0.545, 0.44 + 0.24 * k, -1.36), (0.545, 0.44 + 0.24 * k, -1.72), 0.020, 0.020) for k in range(4)] + [b(0.545, 0.86, z, 0.035, 1.20, 0.05) for z in (-1.36, -1.72)], WD, 0.0130, 620)
    for y, s in ((0.42, CL), (1.34, C2)):
        m.add(b(0, y, -0.95, 0.90, 0.12, 1.70, 0.04), LN, None, 0.0200, 260)
        m.add(ell((0, y + 0.10, -0.30), (0.30, 0.075, 0.17)), LN, None, 0.0150, 240, tone=flat(1.05))
        q = b(0, y + 0.035, -1.16, 0.96, 0.16, 1.24, 0.06).plus(lambda p: -0.018 * np.sin(p[:, 0] * 7 + 2) * np.sin(p[:, 2] * 6))
        m.add(q, s, None, 0.0180, 620, tone=lambda p: 0.86 + 0.24 * (np.sin(p[:, 2] * 34) > 0.2))
    m.bake(reach=0.4, ground=0.0).save()


def rm_chair():
    m = Model("rm_chair")
    bits(m, legs(0.19, 0.18, 0.50, 0.050), DW, 0.0130, 360)
    bits(m, [b(0, 0.515, 0, 0.48, 0.045, 0.46, 0.018), b(0, 0.86, 0.225, 0.40, 0.090, 0.028, 0.012, (-7, 0, 0)), b(0, 1.03, 0.250, 0.46, 0.110, 0.030, 0.014, (-7, 0, 0))], WD, 0.0135, 560)
    bits(m, [lock([(s * 0.20, 0.50, 0.19), (s * 0.205, 0.80, 0.215), (s * 0.215, 1.12, 0.262)], [0.026, 0.024, 0.020], n=8) for s in (-1, 1)] + [cap((s * 0.19, 0.22, -0.18), (s * 0.19, 0.22, 0.18), 0.014, 0.014) for s in (-1, 1)] + [cap((-0.19, 0.27, 0), (0.19, 0.27, 0), 0.014, 0.014)], DW, 0.0110, 620)
    m.bake(reach=0.3, ground=0.0).save()


def rm_stool():
    m = Model("rm_stool")
    m.add(cyl((0, 0.485, 0), 0.215, 0.028, 0.012), WD, None, 0.0125, 320, tone=lambda p: 0.92 + grain(p) + 0.05 * np.sin(np.hypot(p[:, 0], p[:, 2]) * 90))
    a = [math.tau * k / 3 + 0.4 for k in range(3)]
    bits(m, [cap((0.12 * math.sin(q), 0.47, 0.12 * math.cos(q)), (0.20 * math.sin(q), 0.02, 0.20 * math.cos(q)), 0.026, 0.021) for q in a], DW, 0.0115, 360)
    m.add(tor((0, 0.20, 0), 0.158, 0.012), DW, None, 0.0100, 260)
    m.bake(reach=0.3, ground=0.0).save()


def rm_armchair():
    """It has been sat in by one person, for years, and it's gone their shape."""
    m = Model("rm_armchair")
    dent = ell((0, 0.74, -0.06), (0.27, 0.20, 0.27))
    seat = cut(b(0, 0.40, -0.02, 0.62, 0.32, 0.66, 0.09), dent, 0.05)
    back = lock([(0, 0.50, 0.30), (0, 0.88, 0.36), (0, 1.24, 0.44)], [0.115, 0.125, 0.085], n=10)
    back = box((0, 0.86, 0.35), (0.33, 0.42, 0.075), 0.075, (-9, 0, 0)).plus(lambda p: -0.018 * np.exp(-((p[:, 0]) ** 2 + (p[:, 1] - 0.85) ** 2) * 14))
    m.add(U(seat, back, k=0.03), CL, None, 0.0190, 1200, tone=lambda p: 0.92 + 0.10 * np.sin(p[:, 0] * 44) * np.sin(p[:, 1] * 44 + p[:, 2] * 40))
    arm = lambda s: lock([(s * 0.385, 0.62, 0.30), (s * 0.40, 0.68, 0.02), (s * 0.395, 0.62, -0.32)], [0.085, 0.092, 0.088], n=10)
    m.add(U(*[U(arm(s), b(s * 0.39, 0.40, 0.0, 0.13, 0.46, 0.62, 0.05), k=0.04) for s in (-1, 1)]), CL, None, 0.0180, 1100, tone=lambda p: 0.86 + 0.08 * np.sin(p[:, 0] * 44) * np.sin(p[:, 1] * 44 + p[:, 2] * 40))
    m.add(both(U(seat, back, *[arm(s) for s in (-1, 1)]).grow(0.006), U(b(0.20, 0.98, 0.26, 0.20, 0.18, 0.4, 0.01, (0, 0, 8)), b(-0.38, 0.72, -0.10, 0.3, 0.2, 0.17, 0.01, (0, 12, 0)))), C2, None, 0.0130, 420)
    m.add(ell((-0.05, 0.665, 0.10), (0.20, 0.165, 0.085), (-14, 0, 9)), C2, None, 0.0140, 320, tone=lambda p: 0.85 + 0.28 * (np.sin(p[:, 0] * 48) > 0))
    bits(m, [turned(sx * 0.33, z, 0.0, 0.17, 0.040) for sx in (-1, 1) for z in (-0.28, 0.28)], DW, 0.0110, 420)
    m.bake(reach=0.35, ground=0.0).save()


def rm_form():
    """What you sit on when there are too many of you for chairs."""
    m = Model("rm_form")
    bits(m, [b(0, 0.475, z, 2.4, 0.055, 0.155, 0.014) for z in (-0.082, 0.082)], WD, 0.0170, 420)
    bits(m, [b(s * 0.92, 0.225, 0, 0.07, 0.45, 0.30, 0.012) for s in (-1, 1)] + [b(0, 0.22, 0, 1.84, 0.07, 0.045)], DW, 0.0150, 360)
    m.bake(reach=0.3, ground=0.0).save()


def rm_highseat():
    """For whoever's in charge. It's not comfortable. That's rather the point."""
    m = Model("rm_highseat")
    bits(m, [b(0, 0.30, 0, 0.86, 0.60, 0.66, 0.02), b(0, 1.24, 0.31, 0.80, 1.40, 0.07, 0.02)], WD, 0.0190, 700)
    post = [b(s * 0.43, 0.92 + 0.0, 0.31, 0.12, 1.84, 0.12, 0.02) for s in (-1, 1)] + [b(s * 0.43, 0.46, -0.31, 0.12, 0.92, 0.12, 0.02) for s in (-1, 1)] + [b(s * 0.43, 0.94, 0.0, 0.10, 0.09, 0.62, 0.02) for s in (-1, 1)]
    bits(m, post, DW, 0.0170, 900)
    head = lambda s: lock([(s * 0.43, 1.80, 0.31), (s * 0.45, 2.02, 0.26), (s * 0.47, 2.16, 0.08), (s * 0.47, 2.10, -0.10), (s * 0.47, 1.99, -0.17)], [0.070, 0.072, 0.075, 0.062, 0.025], n=12)
    m.add(U(*[U(head(s), ell((s * 0.47, 2.20, 0.10), (0.022, 0.085, 0.05), (28, 0, 0))) for s in (-1, 1)]), DW, None, 0.0130, 900)
    m.add(U(*[ell((s * 0.47 + s2 * 0.055, 2.15, 0.00), 0.017) for s in (-1, 1) for s2 in (-1, 1)]), BR, None, 0.0080, 220)
    knot = [tor((s * 0.17, y, 0.268), 0.105, 0.014, "z") for s in (-1, 1) for y in (0.98, 1.22, 1.46, 1.70)] + [tor((0, y, 0.268), 0.105, 0.014, "z") for y in (1.10, 1.34, 1.58)]
    m.add(U(*knot), RD, None, 0.0110, 1500)
    m.add(ell((0, 0.655, -0.02), (0.36, 0.075, 0.30)).plus(lambda p: 0.010 * np.sin(p[:, 0] * 60) * np.sin(p[:, 2] * 55)), LN, None, 0.0150, 620)
    m.bake(reach=0.4, ground=0.0).save()


# ------------------------------------------------------------------ tables, and what's on them

def rm_table():
    m = Model("rm_table")
    bits(m, [b(0, 0.835, z, 1.60, 0.060, 0.205, 0.012) for z in (-0.318, -0.106, 0.106, 0.318)], WD, 0.0170, 760)
    bits(m, [turned(sx * 0.68, sz * 0.32, 0, 0.81, 0.055) for sx in (-1, 1) for sz in (-1, 1)] + [b(0, 0.75, sz * 0.33, 1.34, 0.09, 0.035) for sz in (-1, 1)] + [b(sx * 0.68, 0.75, 0, 0.035, 0.09, 0.62) for sx in (-1, 1)], DW, 0.0130, 1300)
    m.bake(reach=0.35, ground=0.0).save()


def rm_round():
    m = Model("rm_round")
    m.add(cyl((0, 0.84, 0), 0.60, 0.030, 0.014), WD, None, 0.0170, 520, tone=lambda p: 0.92 + 0.10 * (np.sin(p[:, 0] * 26) > 0) + grain(p))
    m.add(U(rev((0, 0.12, 0), [(0, 0), (0.10, 0), (0.055, 0.12), (0.085, 0.30), (0.050, 0.52), (0.13, 0.69), (0, 0.69)], 0.004), *[lock([(0.03 * math.sin(a), 0.20, 0.03 * math.cos(a)), (0.20 * math.sin(a), 0.15, 0.20 * math.cos(a)), (0.36 * math.sin(a), 0.03, 0.36 * math.cos(a))], [0.050, 0.040, 0.034], n=9) for a in (0.5, 0.5 + math.tau / 3, 0.5 + 2 * math.tau / 3)], k=0.01), DW, None, 0.0135, 900)
    m.bake(reach=0.35, ground=0.0).save()


def rm_longtable():
    """You could seat ten. You could lay out a small whale."""
    m = Model("rm_longtable")
    bits(m, [b(0, 0.845, z, 3.30, 0.075, 0.235, 0.014) for z in (-0.36, -0.12, 0.12, 0.36)], WD, 0.0230, 900)
    tr = []
    for x in (-1.25, 0.0, 1.25):
        tr += [b(x, 0.42, s * 0.20, 0.085, 0.86, 0.085, 0.01, (s * -19, 0, 0)) for s in (-1, 1)] + [b(x, 0.77, 0, 0.09, 0.09, 0.84), b(x, 0.30, 0, 0.07, 0.07, 0.56)]
    bits(m, tr + [b(0, 0.34, 0, 2.7, 0.085, 0.05)], DW, 0.0190, 1200)
    m.bake(reach=0.35, ground=0.0).save()


def rm_teaset():
    """The good cups. You've been given a good cup. That's how you know."""
    m = Model("rm_teaset")
    pot = rev((0, 0, 0), [(0, 0.005), (0.075, 0.005), (0.125, 0.06), (0.120, 0.125), (0.065, 0.175), (0, 0.180)], 0.006)
    pot = U(pot, lock([(0.10, 0.06, 0), (0.175, 0.09, 0), (0.195, 0.165, 0)], [0.030, 0.020, 0.014], n=9), k=0.012)
    pot = pot | lock([(-0.105, 0.150, 0), (-0.185, 0.145, 0), (-0.185, 0.070, 0), (-0.110, 0.050, 0)], [0.012, 0.012], n=12) | ell((0, 0.198, 0), 0.020)
    m.add(pot, GZ, None, 0.0085, 900)
    m.add(both(pot.grow(0.002), F(lambda p: np.abs(p[:, 1] - 0.098) - 0.012)), LN, None, 0.0080, 260)
    for x, z in ((0.24, -0.16), (-0.16, -0.21)):
        cup = cut(rev((x, 0.012, z), [(0, 0), (0.026, 0), (0.046, 0.035), (0.050, 0.065), (0, 0.065)], 0.002), rev((x, 0.024, z), [(0, 0), (0.030, 0.004), (0.042, 0.06), (0, 0.06)], 0.001))
        m.add(cup | tor((x + 0.056, 0.045, z), 0.017, 0.0052, "z") | cyl((x, 0.008, z), 0.076, 0.006, 0.003), LN, None, 0.0065, 520)
        m.add(cyl((x, 0.062, z), 0.043, 0.004), RD, None, 0.0065, 60, tone=flat(0.5))
    m.add(cyl((0.04, 0.010, 0.22), 0.115, 0.008, 0.004), LN, None, 0.0085, 160)
    bits(m, [cyl((0.04 + dx, 0.030 + dy, 0.22 + dz), 0.036, 0.009, 0.004) for dx, dy, dz in ((-0.05, 0, 0), (0.035, 0, 0.045), (0.03, 0, -0.045), (0.0, 0.018, 0.0))], WD, 0.0075, 280, base=1.15)
    m.bake(reach=0.12, ground=0.0).save()


def rm_mugs():
    m = Model("rm_mugs")
    for k, (x, z, a) in enumerate(((0, 0, 0.6), (0.20, 0.10, 2.4), (-0.13, 0.17, 4.4))):
        body = cut(cyl((x, 0.075, z), 0.056, 0.075, 0.006), cyl((x, 0.115, z), 0.046, 0.060))
        m.add(body, WD, None, 0.0080, 420, tone=lambda p, x=x, z=z: 0.86 + 0.20 * (np.sin(np.arctan2(p[:, 0] - x, p[:, 2] - z) * 9) > -0.4))
        m.add(U(tor((x, 0.028, z), 0.056, 0.006), tor((x, 0.120, z), 0.056, 0.006), tor((x + 0.068 * math.sin(a), 0.075, z + 0.068 * math.cos(a)), 0.034, 0.0075, "x", (0, math.degrees(a) + 0, 0))), IR, None, 0.0065, 520)
        m.add(ell((x, 0.146, z), (0.050, 0.022, 0.050)).plus(lambda p: 0.005 * np.sin(p[:, 0] * 120) * np.sin(p[:, 2] * 110)), LN, None, 0.0075, 200)
    m.bake(reach=0.12, ground=0.0).save()


def rm_bottles():
    m = Model("rm_bottles")
    pr = lambda h, r: [(0, 0), (r, 0), (r, h * 0.55), (r * 0.34, h * 0.74), (r * 0.34, h), (0, h)]
    for x, h, r, s in ((-0.24, 0.30, 0.045, BT), (-0.12, 0.24, 0.055, GN), (0.0, 0.33, 0.040, RD), (0.115, 0.22, 0.060, BT), (0.235, 0.29, 0.044, GN)):
        m.add(rev((x, 0, 0), pr(h, r), 0.004), s, None, 0.0080, 260, tone=lambda p: 0.95 + 0.5 * (np.abs(p[:, 0] - x + 0.02) < 0.008))
        m.add(cyl((x, h + 0.012, 0), 0.013, 0.016, 0.003), WD, None, 0.0065, 60)
        m.add(both(cyl((x, h * 0.28, 0), r + 0.0025, h * 0.13), F(lambda p: p[:, 2] + 0.005)), PP, None, 0.0070, 90)
    m.bake(reach=0.12, ground=0.0).save()


def rm_buns():
    """Six to a tray. They come out as the colour you left them."""
    m = Model("rm_buns")
    m.add(cut(b(0, 0.022, 0, 0.66, 0.044, 0.46, 0.012), b(0, 0.045, 0, 0.62, 0.05, 0.42, 0.01)), IR, None, 0.0100, 420)
    bun = [ell((x, 0.062, z), (0.088, 0.062, 0.086)).plus(lambda p, x=x, z=z: -0.006 * np.sin((p[:, 0] - x) * 30) * np.sin((p[:, 2] - z) * 28)) for x in (-0.20, 0.0, 0.20) for z in (-0.10, 0.10)]
    m.add(both(U(*bun), above(0.020)), WD, None, 0.0095, 900, tone=lambda p: 0.82 + 0.34 * sm(0.05, 0.12, p[:, 1]))
    m.bake(reach=0.12, ground=0.0).save()


def rm_loaf():
    m = Model("rm_loaf")
    f = ell((0, 0.075, 0), (0.22, 0.090, 0.115))
    cuts = U(*[box((x, 0.165, 0), (0.012, 0.030, 0.10), 0.006, (0, 28, 0)) for x in (-0.10, 0.0, 0.10)])
    m.add(both(cut(f, cuts, 0.01), above(0.0)), WD, None, 0.0095, 620, tone=lambda p: 0.80 + 0.34 * sm(0.04, 0.15, p[:, 1]))
    m.add(b(0, 0.004, 0, 0.56, 0.020, 0.32, 0.006), DW, None, 0.0100, 160)
    m.bake(reach=0.12, ground=-0.01).save()


def rm_candle():
    m = Model("rm_candle")
    m.add(U(cyl((0, 0.010, 0), 0.075, 0.008, 0.004), cyl((0, 0.032, 0), 0.026, 0.022, 0.004), tor((0.085, 0.020, 0), 0.022, 0.006, "z")), BR, None, 0.0070, 360)
    m.add(cyl((0, 0.115, 0), 0.019, 0.075, 0.004) | ell((0.014, 0.080, 0.010), (0.010, 0.030, 0.009)), LN, None, 0.0065, 240)
    m.add(rev((0, 0.192, 0), [(0, 0), (0.011, 0.012), (0.007, 0.034), (0, 0.062)], 0.002), GL, None, 0.0055, 100)
    m.bake(reach=0.08, ground=0.0).save()


def rm_book():
    """Open, on a stand, at the bit you're not supposed to read."""
    m = Model("rm_book")
    m.add(U(rev((0, 0, 0), [(0, 0), (0.20, 0), (0.18, 0.05), (0.05, 0.10), (0.045, 0.80), (0.07, 0.94), (0, 0.94)], 0.006)), DW, None, 0.0130, 460)
    m.add(b(0, 1.00, 0.0, 0.66, 0.030, 0.46, 0.008, (24, 0, 0)), WD, None, 0.0120, 240)
    pg = lambda s: box((s * 0.150, 1.045, -0.002), (0.146, 0.020, 0.185), 0.010, (24, 0, s * 5))
    m.add(U(pg(1), pg(-1)), PP, None, 0.0100, 420, tone=lambda p: np.where((np.sin(p[:, 2] * 210) > 0.55) & (np.abs(np.abs(p[:, 0]) - 0.15) < 0.105) & (p[:, 1] > 0.99), 0.62, 1.04))
    m.add(box((0, 1.028, 0.0), (0.302, 0.010, 0.198), 0.006, (24, 0, 0)), RD, None, 0.0100, 240)
    m.bake(reach=0.2, ground=0.0).save()


# ------------------------------------------------------------------ against the wall

def rm_dresser():
    m = Model("rm_dresser")
    bits(m, [b(0, 0.47, -0.25, 1.36, 0.80, 0.46, 0.012), b(0, 1.50, -0.030, 1.30, 1.12, 0.030)], WD, 0.0210, 520)
    bits(m, [b(0, 0.905, -0.26, 1.46, 0.050, 0.54, 0.014), b(0, 0.05, -0.25, 1.40, 0.10, 0.50, 0.01), b(0, 2.09, -0.13, 1.44, 0.075, 0.30, 0.02)] + [b(s * 0.665, 1.50, -0.12, 0.050, 1.14, 0.24) for s in (-1, 1)] + [b(0, y, -0.12, 1.30, 0.035, 0.22) for y in (1.28, 1.66)], DW, 0.0180, 900)
    bits(m, [b(s * 0.34, 0.42, -0.487, 0.58, 0.52, 0.022, 0.010) for s in (-1, 1)] + [b(s * 0.34, 0.78, -0.487, 0.58, 0.13, 0.022, 0.010) for s in (-1, 1)], WD, 0.0140, 460, base=1.08)
    m.add(U(*[ell((s * 0.34, 0.78, -0.51), 0.020) for s in (-1, 1)], *[ell((s * 0.10, 0.46, -0.51), 0.020) for s in (-1, 1)]), BR, None, 0.0085, 240)
    pl = [cyl((x, y, -0.085), 0.130, 0.010, 0.006, "z", (-12, 0, 0)) for y in (1.445, 1.825) for x in (-0.46, -0.155, 0.155, 0.46)]
    m.add(U(*pl), LN, None, 0.0110, 1200, tone=flat(1.05))
    m.add(U(*[tor((x, y, -0.092), 0.095, 0.010, "z", (-12, 0, 0)) for y in (1.445, 1.825) for x in (-0.46, -0.155, 0.155, 0.46)]), GZ, None, 0.0095, 1200)
    m.add(U(rev((-0.42, 0.93, -0.25), [(0, 0), (0.07, 0), (0.11, 0.08), (0.075, 0.20), (0.09, 0.25), (0, 0.25)], 0.006), rev((0.44, 0.93, -0.24), [(0, 0), (0.08, 0), (0.13, 0.055), (0.135, 0.09), (0, 0.09)], 0.006)), GZ, None, 0.0110, 520, tone=flat(0.9))
    m.bake(reach=0.3, ground=0.0).save()


def rm_shelves():
    """Floor to ceiling. It's not that they've read them. It's that they might."""
    m = Model("rm_shelves")
    bits(m, [b(s * 0.62, 1.12, -0.17, 0.055, 2.24, 0.34, 0.01) for s in (-1, 1)] + [b(0, y, -0.17, 1.22, 0.045, 0.32) for y in (0.10, 0.54, 0.98, 1.42, 1.86, 2.24)] + [b(0, 1.12, -0.012, 1.24, 2.2, 0.024)], DW, 0.0200, 1100)
    r = np.random.default_rng(12)
    sets = {RD: [], GN: [], C2: [], CL: [], PP: []}
    for y in (0.125, 0.565, 1.005, 1.445, 1.885):
        x = -0.57
        while x < 0.52:
            w, h, lean = r.uniform(0.032, 0.070), r.uniform(0.22, 0.345), 0.0
            if r.random() < 0.10:
                x += r.uniform(0.05, 0.16)
                lean = r.uniform(6, 14)
                if x > 0.48:
                    break
            sets[[RD, GN, C2, CL, PP][r.integers(5)]].append(b(x + w / 2, y + h / 2, -0.18 - r.uniform(0, 0.03), w * 0.94, h, 0.21, 0.006, (0, 0, lean)))
            x += w + (0.05 if lean else 0.001)
    for s, fs in sets.items():
        bits(m, fs, s, 0.0125, 110 * len(fs) // 2 + 100, amount=0.16)
    m.bake(reach=0.25, ground=0.0).save()


def rm_wardrobe():
    m = Model("rm_wardrobe")
    bits(m, [b(0, 1.02, -0.30, 1.24, 1.86, 0.56, 0.014)], WD, 0.0230, 300)
    bits(m, [b(0, 2.00, -0.31, 1.38, 0.10, 0.68, 0.03), b(0, 0.06, -0.30, 1.32, 0.12, 0.62, 0.02), b(0, 1.02, -0.592, 0.030, 1.74, 0.02)], DW, 0.0190, 460)
    bits(m, [b(s * 0.31, y, -0.590, 0.46, h, 0.022, 0.010) for s in (-1, 1) for y, h in ((1.42, 0.78), (0.52, 0.70))], WD, 0.0150, 560, base=1.10)
    m.add(U(*[ell((s * 0.065, 1.02, -0.612), 0.024) for s in (-1, 1)]), BR, None, 0.0090, 160)
    m.add(both(b(0.05, 0.62, -0.60, 0.06, 0.30, 0.05, 0.02).plus(lambda p: 0.006 * np.sin(p[:, 1] * 40)), F(lambda p: p[:, 1] - 0.76)), RD, None, 0.0110, 160)
    m.bake(reach=0.35, ground=0.0).save()


def rm_shelf():
    """Jars. Nobody's allowed to ask about the third one."""
    m = Model("rm_shelf")
    bits(m, [b(0, 0, -0.13, 1.20, 0.040, 0.26, 0.008), b(-0.42, -0.10, -0.09, 0.040, 0.18, 0.16), b(0.42, -0.10, -0.09, 0.040, 0.18, 0.16)], DW, 0.0140, 420)
    jar = lambda x, h, r: rev((x, 0.02, -0.13), [(0, 0), (r * 0.85, 0), (r, h * 0.15), (r, h * 0.75), (r * 0.7, h * 0.92), (r * 0.75, h), (0, h)], 0.004)
    m.add(U(jar(-0.44, 0.26, 0.085), jar(0.20, 0.20, 0.075)), GZ, None, 0.0105, 520)
    m.add(U(jar(-0.22, 0.20, 0.070), jar(0.44, 0.24, 0.070)), BT, None, 0.0105, 460)
    m.add(jar(0.0, 0.23, 0.075), RD, None, 0.0105, 260)
    m.add(U(*[cyl((x, 0.03 + h, -0.13), r, 0.014, 0.006) for x, h, r in ((-0.44, 0.26, 0.070), (0.20, 0.20, 0.062), (-0.22, 0.20, 0.060), (0.44, 0.24, 0.060), (0.0, 0.23, 0.064))]), LN, None, 0.0100, 420)
    m.bake(reach=0.15).save()


def rm_pans():
    m = Model("rm_pans")
    m.add(cap((-0.62, 0, -0.10), (0.62, 0, -0.10), 0.018, 0.018) | cap((-0.52, 0, 0), (-0.52, 0, -0.10), 0.014, 0.014) | cap((0.52, 0, 0), (0.52, 0, -0.10), 0.014, 0.014), IR, None, 0.0110, 360)
    for x, r, s in ((-0.44, 0.145, BR), (-0.13, 0.115, IR), (0.14, 0.165, BR), (0.45, 0.100, IR)):
        m.add(cut(cyl((x, -0.34 - r * 0.5, -0.075), r, 0.040, 0.010, "z"), cyl((x, -0.34 - r * 0.5, -0.115), r - 0.014, 0.045, 0.006, "z")), s, None, 0.0110, 420, tone=lambda p: 1.0 + 0.12 * np.sin(np.hypot(p[:, 0] - x, p[:, 1] + 0.34 + r * 0.5) * 90))
        m.add(cap((x, -0.02, -0.105), (x, -0.36, -0.080), 0.014, 0.017), IR, None, 0.0100, 120)
    m.bake(reach=0.15).save()


def rm_pegs():
    m = Model("rm_pegs")
    m.add(b(0, 0, -0.018, 1.36, 0.115, 0.036, 0.010), WD, None, 0.0125, 200, tone=lambda p: 0.95 + grain(p))
    m.add(U(*[cap((x, -0.005, -0.02), (x, 0.030, -0.125), 0.014, 0.019) for x in (-0.52, -0.17, 0.17, 0.52)]), DW, None, 0.0100, 360)
    m.bake(reach=0.15).save()


def rm_coat():
    """Hung up wet, by the look of it, some time ago."""
    m = Model("rm_coat")
    f = lock([(0, 0.0, -0.10), (0, -0.16, -0.105), (0, -0.60, -0.115), (0, -1.02, -0.12)], [0.045, 0.165, 0.190, 0.225], 0.42, (0, 0, -1), 14).plus(lambda p: 0.012 * np.sin(p[:, 0] * 34 + p[:, 1] * 2) * sm(-0.1, -0.7, p[:, 1]))
    sl = U(*[lock([(s * 0.11, -0.10, -0.10), (s * 0.215, -0.32, -0.10), (s * 0.225, -0.60, -0.115)], [0.062, 0.058, 0.050], 0.8, (0, 0, -1), 10) for s in (-1, 1)])
    m.add(U(f, sl, k=0.02), CL, None, 0.0145, 1100, tone=lambda p: 0.92 + 0.07 * np.sin(p[:, 0] * 26))
    m.add(U(*[ell((0.030, -0.24 - 0.14 * k, -0.198 - 0.006 * k), 0.015) for k in range(4)]), BR, None, 0.0070, 200)
    m.add(U(*[lock([(s * 0.02, -0.03, -0.155), (s * 0.085, -0.10, -0.185), (s * 0.045, -0.21, -0.195)], [0.028, 0.034, 0.014], 0.45, (0, 0, -1), 8) for s in (-1, 1)]), C2, None, 0.0100, 260)
    m.bake(reach=0.2).save()


def rm_clock():
    """It's the only thing in here older than the owner. The two of them have an understanding."""
    m = Model("rm_clock")
    case = cut(b(0, 1.02, -0.17, 0.42, 1.24, 0.28, 0.012), b(0, 1.02, -0.30, 0.26, 0.98, 0.20, 0.01))
    bits(m, [case, b(0, 0.24, -0.19, 0.54, 0.44, 0.36, 0.016), b(0, 1.88, -0.19, 0.54, 0.52, 0.36, 0.016)], WD, 0.0170, 1100)
    top = ext((0, 2.14, -0.19), [(-0.31, 0), (0.31, 0), (0.29, 0.06), (0.10, 0.10), (0.0, 0.21), (-0.10, 0.10), (-0.29, 0.06)], 0.19, 0.012)
    bits(m, [top, b(0, 0.03, -0.19, 0.60, 0.07, 0.42, 0.012), b(0, 0.47, -0.19, 0.58, 0.045, 0.40, 0.012), b(0, 1.62, -0.19, 0.58, 0.045, 0.40, 0.012)], DW, 0.0150, 760)
    m.add(cyl((0, 1.89, -0.378), 0.190, 0.010, 0.004, "z"), PP, None, 0.0110, 260, tone=flat(1.08))
    m.add(tor((0, 1.89, -0.385), 0.196, 0.017, "z"), BR, None, 0.0100, 420)
    m.add(U(*[box((0.150 * math.sin(a), 1.89 + 0.150 * math.cos(a), -0.391), (0.006, 0.017, 0.004), 0.002, (0, 0, -math.degrees(a))) for a in np.arange(12) * math.tau / 12]), BK, None, 0.0055, 420, lo=(-0.2, 1.7, -0.41), hi=(0.2, 2.1, -0.37))
    m.add(ell((0, 2.33, -0.24), (0.040, 0.046, 0.040)), BR, None, 0.0090, 140)
    m.add(b(0, 1.02, -0.200, 0.27, 0.99, 0.040), BK, None, 0.0160, 60)
    m.bake(reach=0.25, ground=0.0).save()


def rm_pendulum():
    m = Model("rm_pendulum")
    m.add(cap((0, 0, 0), (0, -0.66, 0), 0.008, 0.008), BR, None, 0.0065, 110)
    m.add(cyl((0, -0.70, 0), 0.078, 0.014, 0.010, "z"), BR, None, 0.0080, 260, tone=flat(1.1))
    m.bake(reach=0.05).save()


def rm_window():
    """The inside of a window. The outside of it's somebody else's job. Hole: 1.10 by 1.24, middle at nought."""
    m = Model("rm_window")
    bits(m, [b(0, 0.685, -0.030, 1.42, 0.13, 0.10, 0.014), b(-0.625, 0, -0.030, 0.14, 1.26, 0.085, 0.012), b(0.625, 0, -0.030, 0.14, 1.26, 0.085, 0.012), b(0, -0.665, -0.095, 1.50, 0.075, 0.27, 0.016)], WD, 0.0160, 700)
    bits(m, [b(0, 0, 0.02, 0.055, 1.24, 0.05), b(0, 0.12, 0.02, 1.12, 0.050, 0.05)] + [b(s * 0.275, 0, 0.02, 0.028, 1.24, 0.035) for s in (-1, 1)] + [b(0, -0.30, 0.02, 1.12, 0.028, 0.035)], WD, 0.0130, 560, base=1.05)
    m.bake(reach=0.15).save()


def rm_curtains():
    m = Model("rm_curtains")
    m.add(cap((-0.86, 0.80, -0.115), (0.86, 0.80, -0.115), 0.019, 0.019) | ell((-0.88, 0.80, -0.115), 0.036) | ell((0.88, 0.80, -0.115), 0.036), BR, None, 0.0115, 360)
    def side(s):
        x = lambda y: s * (0.655 + 0.050 * sm(-0.1, -0.85, y) - 0.085 * np.exp(-((y + 0.12) * 5.5) ** 2) * -1)
        w = lambda y: 0.165 - 0.075 * np.exp(-((y + 0.12) * 5.0) ** 2)
        return F(lambda p: np.maximum(np.maximum(np.abs(p[:, 0] - x(p[:, 1])) - w(p[:, 1]), np.abs(p[:, 2] + 0.115 + 0.022 * np.sin((p[:, 0] - x(p[:, 1])) / w(p[:, 1]) * 9.5)) - 0.022), np.abs(p[:, 1] + 0.05) - 0.86) * 0.72)
    m.add(U(side(1), side(-1)), CL, None, 0.0145, 1700, tone=lambda p: 0.86 + 0.16 * np.sin(p[:, 0] * 58) + 0.10 * (np.abs(p[:, 1] + 0.84) < 0.04))
    m.add(U(*[tor((s * 0.735, -0.12, -0.115), 0.098, 0.016, "y", None, (1, 0.6)) for s in (-1, 1)]), C2, None, 0.0110, 360)
    m.bake(reach=0.15).save()


def rm_door():
    """The front door, from the side you leave by."""
    m = Model("rm_door")
    bits(m, [b(-0.45 + 0.18 * k, 1.06, -0.035, 0.172, 2.10, 0.055, 0.008) for k in range(6)], WD, 0.0180, 760)
    bits(m, [b(-0.63, 1.12, -0.030, 0.15, 2.26, 0.12, 0.014), b(0.63, 1.12, -0.030, 0.15, 2.26, 0.12, 0.014), b(0, 2.24, -0.030, 1.46, 0.17, 0.14, 0.016), b(0, 0.40, -0.075, 0.98, 0.13, 0.035), b(0, 1.66, -0.075, 0.98, 0.13, 0.035), box((0, 1.03, -0.075), (0.68, 0.055, 0.016), 0.008, (0, 0, 52))], DW, 0.0165, 900)
    m.add(U(*[b(-0.32, y, -0.100, 0.42, 0.055, 0.018, 0.008) for y in (0.40, 1.66)], b(0.40, 1.06, -0.085, 0.10, 0.20, 0.022, 0.01)), IR, None, 0.0110, 360)
    m.add(U(tor((0.40, 1.02, -0.112), 0.042, 0.010, "z"), cap((0.40, 1.10, -0.10), (0.40, 1.06, -0.115), 0.012, 0.012)), BR, None, 0.0085, 240)
    m.bake(reach=0.25, ground=0.0).save()


# ------------------------------------------------------------------ keeping warm

def rm_hearth():
    """A proper one. You could stand a small child in it. People have, to get at the chimney."""
    m = Model("rm_hearth")
    r = np.random.default_rng(9)
    st = []
    for s in (-1, 1):
        for k in range(5):
            st.append(b(s * (0.79 + r.uniform(-0.01, 0.01)), 0.125 + k * 0.25, -0.27, 0.36 + r.uniform(-0.03, 0.03), 0.243, 0.54 + r.uniform(-0.02, 0.03), 0.035))
    for k in range(5):
        a = (k - 2) * 0.30
        st.append(box((0.0 + 1.16 * math.sin(a) * 0.62, 1.22 + 0.10 * math.cos(a * 1.4), -0.30), (0.165, 0.14, 0.25), 0.030, (0, 0, -math.degrees(a) * 0.35)))
    for y, n in ((1.66, 5), (1.92, 4), (2.18, 5), (2.44, 4), (2.70, 4), (2.96, 3)):
        w = 1.62 - (y - 1.66) * 0.52
        for k in range(n):
            st.append(b(-w / 2 + (k + 0.5) * w / n, y, -0.21, w / n * 0.985, 0.252, 0.40 - (y - 1.6) * 0.05, 0.030))
    lump = lambda p: 0.010 * np.sin(p[:, 0] * 15 + p[:, 1] * 9) * np.sin(p[:, 1] * 17) * np.sin(p[:, 2] * 14)
    m.add(U(*st).plus(lump), ST, None, 0.0220, 3000, tone=clumps(st, 0.16, 4, 0.98, lambda p: 0.10 * sm(0.0, 0.5, p[:, 1]) - 0.10))
    m.add(b(0, 0.60, -0.030, 1.30, 1.30, 0.05), BK, None, 0.0300, 60)
    m.add(b(0, 0.035, -0.50, 2.10, 0.075, 0.98, 0.03).plus(lump), ST, None, 0.0220, 360, tone=lambda p: 0.80 + 0.12 * np.sin(np.floor(p[:, 0] * 3.0) * 2.1 + np.floor(p[:, 2] * 3) * 1.3))
    m.add(b(0, 1.50, -0.33, 2.08, 0.115, 0.62, 0.022), DW, None, 0.0180, 260, tone=lambda p: 0.98 + grain(p) * 1.5)
    lg = [cap((-0.34, 0.135, -0.30), (0.32, 0.150, -0.34), 0.066, 0.058), cap((-0.28, 0.150, -0.17), (0.34, 0.130, -0.16), 0.060, 0.060), cap((-0.24, 0.255, -0.27), (0.26, 0.245, -0.20), 0.058, 0.052)]
    m.add(U(*lg).plus(lambda p: 0.006 * np.sin(p[:, 0] * 40)), BK, None, 0.0140, 520, tone=flat(1.3))
    m.add(U(*[ell((x, 0.105, z), (0.055, 0.035, 0.05)) for x, z in ((-0.20, -0.24), (0.02, -0.33), (0.16, -0.22), (-0.05, -0.18), (0.27, -0.30), (-0.32, -0.34))]), GL, None, 0.0130, 320)
    m.add(U(*[U(cap((s * 0.42, 0.06, -0.16), (s * 0.42, 0.10, -0.52), 0.016, 0.016), cap((s * 0.42, 0.06, -0.50), (s * 0.42, 0.34, -0.50), 0.017, 0.015), ell((s * 0.42, 0.37, -0.50), 0.030)) for s in (-1, 1)]), IR, None, 0.0115, 460)
    m.bake(reach=0.45, ground=0.0).save()


def rm_range():
    m = Model("rm_range")
    m.add(U(b(0, 0.46, -0.32, 1.04, 0.62, 0.56, 0.03), b(0, 0.82, -0.33, 1.16, 0.070, 0.66, 0.02), b(0, 0.14, -0.32, 1.10, 0.05, 0.60, 0.015)), IR, None, 0.0190, 700, tone=lambda p: 0.95 + 0.05 * np.sin(p[:, 0] * 9))
    m.add(U(*[turned(sx * 0.46, z, 0, 0.13, 0.045) for sx in (-1, 1) for z in (-0.10, -0.54)], cyl((0.30, 1.75, -0.20), 0.082, 0.95, 0.004), tor((0.30, 0.90, -0.20), 0.090, 0.024), tor((0.30, 1.70, -0.20), 0.086, 0.016)), IR, None, 0.0155, 900, tone=flat(0.85))
    m.add(U(b(-0.25, 0.48, -0.605, 0.42, 0.38, 0.03, 0.012), b(0.27, 0.56, -0.605, 0.40, 0.22, 0.03, 0.012)), IR, None, 0.0130, 360, tone=flat(1.35))
    m.add(U(cap((-0.42, 0.72, -0.665), (0.44, 0.72, -0.665), 0.015, 0.015), ell((-0.08, 0.48, -0.632), 0.022), ell((0.27, 0.50, -0.632), 0.022), b(0, 0.855, -0.33, 1.17, 0.014, 0.67, 0.006)), BR, None, 0.0110, 520)
    m.add(U(*[b(0.27 - 0.13 + 0.065 * k, 0.60, -0.618, 0.030, 0.11, 0.016, 0.006) for k in range(5)]), GL, None, 0.0085, 240)
    pan = cut(cyl((-0.27, 0.965, -0.30), 0.175, 0.10, 0.012), cyl((-0.27, 1.02, -0.30), 0.158, 0.10))
    m.add(pan | tor((-0.27, 1.065, -0.30), 0.172, 0.012) | cap((-0.45, 1.02, -0.30), (-0.52, 1.03, -0.30), 0.018, 0.018) | cap((-0.09, 1.02, -0.30), (-0.02, 1.03, -0.30), 0.018, 0.018), BR, None, 0.0115, 700)
    m.add(cyl((-0.27, 1.035, -0.30), 0.156, 0.010), RD, None, 0.0120, 120, tone=lambda p: 0.8 + 0.25 * np.sin(p[:, 0] * 50) * np.sin(p[:, 2] * 46))
    ket = U(rev((0.22, 0.86, -0.42), [(0, 0), (0.105, 0), (0.115, 0.06), (0.075, 0.15), (0.030, 0.17), (0, 0.17)], 0.008), lock([(0.12, 0.90, -0.42), (0.05, 0.94, -0.42), (0.02, 1.02, -0.42)], [0.024, 0.017, 0.013], n=8), k=0.01) | tor((0.22, 1.035, -0.42), 0.085, 0.010, "z") | ell((0.22, 1.045, -0.42), 0.018)
    m.add(ket, IR, None, 0.0100, 620, tone=flat(1.25))
    m.bake(reach=0.35, ground=0.0).save()


def rm_oven():
    """Brick, round, and hot enough that nobody's ever measured it twice."""
    m = Model("rm_oven")
    dome = both(ell((0, 0.92, -0.62), (0.98, 1.02, 0.80)), above(0.0), k=0.01) | b(0, 0.44, -0.62, 2.04, 0.88, 1.24, 0.03)
    mouth = both(cyl((0, 1.02, -1.3), 0.37, 0.75, 0.0, "z"), above(0.98)) | b(0, 0.99, -1.3, 0.74, 0.12, 1.50, 0.0)
    mouth = both(mouth, F(lambda p: p[:, 2] + 0.42))
    ro = lambda p: np.floor(p[:, 1] / 0.115)
    ang = lambda p: np.where(p[:, 1] < 0.88, (p[:, 0] + p[:, 2]) / 0.26, np.arctan2(p[:, 0], p[:, 2] + 0.62) * 3.6)
    brick = lambda p: np.maximum(np.exp(-(((p[:, 1] / 0.115) % 1.0 - 0.5) ** 2 - 0.25) ** 2 * 2000), np.exp(-((((ang(p) + 0.5 * (ro(p) % 2)) % 1.0) - 0.5) ** 2 - 0.25) ** 2 * 1500))
    m.add(cut(dome, mouth).plus(lambda p: 0.012 * brick(p)), RD, None, 0.0190, 4200, tone=lambda p: (0.92 + 0.12 * np.sin(ro(p) * 5.1 + np.floor(ang(p) + 0.5 * (ro(p) % 2)) * 2.7)) * (1 - 0.0 * brick(p)))
    arch = [box((0.43 * math.sin(a), 1.02 + 0.43 * math.cos(a), -1.29), (0.052, 0.085, 0.075), 0.012, (0, 0, -math.degrees(a))) for a in np.linspace(-1.5, 1.5, 11)]
    bits(m, arch, ST, 0.0140, 1100, base=1.05)
    m.add(b(0, 0.925, -1.33, 1.20, 0.085, 0.30, 0.015), ST, None, 0.0170, 160)
    m.add(both(both(cyl((0, 1.0, -0.47), 0.36, 0.05, 0.0, "z"), above(0.96)), F(lambda p: p[:, 2] + 0.0)), GL, None, 0.0200, 120, tone=lambda p: 0.5 + 0.7 * sm(1.35, 1.0, p[:, 1]))
    m.add(b(0, 2.40, -0.55, 0.42, 1.10, 0.42, 0.02).plus(lambda p: 0.010 * np.exp(-(((p[:, 1] / 0.115) % 1.0 - 0.5) ** 2 - 0.25) ** 2 * 2000)), RD, None, 0.0200, 700, tone=lambda p: 0.90 + 0.10 * np.sin(ro(p) * 5.1))
    m.bake(reach=0.45, ground=0.0).save()


def rm_firepit():
    """Down the middle of the hall. Everybody gets a warm front and a cold back, and you take turns."""
    m = Model("rm_firepit")
    r = np.random.default_rng(3)
    st = [b(-1.5 + 0.30 * k + r.uniform(-0.02, 0.02), 0.13, s * 0.55, 0.285, 0.26 + r.uniform(-0.03, 0.03), 0.24, 0.045) for k in range(11) for s in (-1, 1)]
    st += [b(s * 1.66, 0.13, z, 0.25, 0.27, 0.285, 0.045) for z in (-0.36, -0.06, 0.24, 0.48) for s in (-1, 1)]
    m.add(U(*st).plus(lambda p: 0.010 * np.sin(p[:, 0] * 14) * np.sin(p[:, 1] * 17 + p[:, 2] * 12)), ST, None, 0.0220, 2600, tone=clumps(st, 0.15, 6, 0.95))
    m.add(b(0, 0.05, 0, 3.2, 0.10, 0.95).plus(lambda p: 0.020 * np.sin(p[:, 0] * 9) * np.sin(p[:, 2] * 11)), BK, None, 0.0260, 420, tone=flat(1.5))
    lg = [cap((-1.2, 0.17, -0.12), (-0.45, 0.20, 0.14), 0.075, 0.065), cap((-0.5, 0.18, -0.18), (0.25, 0.17, 0.05), 0.070, 0.070), cap((0.1, 0.19, 0.18), (0.85, 0.18, -0.10), 0.075, 0.062), cap((0.6, 0.18, 0.16), (1.25, 0.20, -0.04), 0.066, 0.070), cap((-0.85, 0.30, 0.06), (-0.10, 0.31, -0.10), 0.062, 0.056), cap((0.25, 0.31, -0.06), (0.95, 0.30, 0.08), 0.060, 0.060)]
    m.add(U(*lg), BK, None, 0.0170, 900, tone=flat(1.2))
    m.add(U(*[ell((x, 0.125, z), (0.085, 0.045, 0.075)) for x, z in zip(np.linspace(-1.25, 1.25, 13), 0.20 * np.sin(np.arange(13) * 2.3))]), GL, None, 0.0190, 620)
    m.bake(reach=0.4, ground=0.0).save()


# ------------------------------------------------------------------ hanging up

def rm_wheel():
    """A cartwheel, and eight candles. The cart's been told."""
    m = Model("rm_wheel")
    m.add(tor((0, 0, 0), 0.60, 0.052, "y", None, (0.8, 1.0)), WD, None, 0.0160, 900, tone=lambda p: 0.95 + 0.08 * np.sin(np.arctan2(p[:, 0], p[:, 2]) * 8))
    bits(m, [cap((0.06 * math.sin(a), 0, 0.06 * math.cos(a)), (0.58 * math.sin(a), 0, 0.58 * math.cos(a)), 0.026, 0.022) for a in np.arange(8) * math.tau / 8] + [cyl((0, 0, 0), 0.095, 0.085, 0.02)], DW, 0.0130, 900)
    m.add(U(*[cap((0.56 * math.sin(a), 0.03, 0.56 * math.cos(a)), (0, 0.85, 0), 0.0085, 0.0085) for a in np.arange(4) * math.tau / 4 + 0.4], tor((0, 0.88, 0), 0.035, 0.010, "x")), IR, None, 0.0080, 620)
    a8 = [(0.60 * math.sin(a), 0.60 * math.cos(a)) for a in np.arange(8) * math.tau / 8 + 0.2]
    m.add(U(*[cyl((x, 0.095, z), 0.026, 0.058, 0.006) for x, z in a8]), LN, None, 0.0095, 620)
    m.add(U(*[rev((x, 0.155, z), [(0, 0), (0.015, 0.016), (0.009, 0.045), (0, 0.082)], 0.002) for x, z in a8]), GL, None, 0.0075, 560)
    m.bake(reach=0.2).save()


def rm_lantern():
    """Hangs from its ring, which is at nought."""
    m = Model("rm_lantern")
    m.add(U(tor((0, -0.045, 0), 0.040, 0.009, "z"), cyl((0, -0.130, 0), 0.050, 0.022, 0.006, rad2=0.026), cyl((0, -0.165, 0), 0.105, 0.014, 0.006), cyl((0, -0.425, 0), 0.110, 0.020, 0.008), *[cap((0.088 * math.sin(a), -0.17, 0.088 * math.cos(a)), (0.088 * math.sin(a), -0.42, 0.088 * math.cos(a)), 0.0085, 0.0085) for a in np.arange(4) * math.tau / 4 + 0.7]), IR, None, 0.0085, 900)
    m.add(cyl((0, -0.295, 0), 0.072, 0.115, 0.02), GL, None, 0.0110, 260, tone=lambda p: 0.75 + 0.6 * np.exp(-((p[:, 1] + 0.31) * 11) ** 2))
    m.bake(reach=0.08).save()


def rm_herbs():
    m = Model("rm_herbs")
    m.add(cap((-0.62, 0, 0), (0.62, 0, 0), 0.016, 0.016), DW, None, 0.0110, 160)
    for x, s, n in ((-0.46, LF, 9), (-0.14, C2, 8), (0.18, LF, 10), (0.48, PP, 8)):
        r = np.random.default_rng(int(x * 100) + 90)
        st = [lock([(x, -0.03, 0), (x + 0.03 * math.sin(a), -0.17, 0.03 * math.cos(a)), (x + (0.085 + r.uniform(-0.02, 0.03)) * math.sin(a), -0.38 + r.uniform(-0.05, 0.05), 0.085 * math.cos(a))], [0.008, 0.020, 0.030, 0.012], n=8) for a in np.arange(n) * math.tau / n]
        m.add(U(*st, k=0.006), s, None, 0.0120, 460, tone=lambda p: 0.9 + 0.12 * np.sin(p[:, 0] * 60 + p[:, 1] * 40))
        m.add(tor((x, -0.065, 0), 0.016, 0.009), RD, None, 0.0080, 80)
    m.bake(reach=0.12).save()


# ------------------------------------------------------------------ the pub

def rm_bar():
    """One length of bar. Put as many end to end as you've thirsty people."""
    m = Model("rm_bar")
    bits(m, [b(-0.80 + 0.20 * k + 0.0, 0.50, 0, 0.194, 0.94, 0.42, 0.006) for k in range(9)], WD, 0.0200, 700)
    bits(m, [b(0, 1.03, -0.02, 1.84, 0.085, 0.66, 0.026), b(0, 0.07, -0.01, 1.82, 0.13, 0.48, 0.012), b(0, 0.93, -0.215, 1.80, 0.05, 0.05)], DW, 0.0180, 560)
    m.add(U(cap((-0.90, 0.24, -0.34), (0.90, 0.24, -0.34), 0.022, 0.022), *[cap((x, 0.24, -0.34), (x, 0.17, -0.22), 0.015, 0.018) for x in (-0.62, 0.62)]), BR, None, 0.0120, 360)
    m.bake(reach=0.35, ground=0.0).save()


def rm_kegs():
    m = Model("rm_kegs")
    keg = lambda x, y: rev((0, -0.36, 0), [(0, 0), (0.24, 0), (0.285, 0.18), (0.30, 0.36), (0.285, 0.54), (0.24, 0.72), (0, 0.72)], 0.01).rot((90, 0, 0)).move((x, y, -0.42))
    P = [(-0.64, 0.46), (0.0, 0.46), (0.64, 0.46), (-0.32, 1.02), (0.32, 1.02)]
    st = [keg(x, y) for x, y in P]
    m.add(U(*st), WD, None, 0.0190, 2200, tone=lambda p: 0.92 + 0.10 * (np.sin(np.arctan2(p[:, 1] - np.where(p[:, 1] < 0.74, 0.46, 1.02), p[:, 0] - np.where(p[:, 1] < 0.74, np.round(p[:, 0] / 0.64) * 0.64, np.where(p[:, 0] < 0, -0.32, 0.32))) * 12) > -0.3))
    m.add(U(*[tor((x, y, -0.42 + z), 0.290, 0.016, "z") for x, y in P for z in (-0.20, 0.20)], *[tor((x, y, -0.42 + z), 0.252, 0.016, "z") for x, y in P for z in (-0.33, 0.33)]), IR, None, 0.0150, 2200)
    bits(m, [b(0, 0.09, z, 1.98, 0.13, 0.12, 0.012) for z in (-0.20, -0.62)] + [b(s * 0.97, 0.20, -0.41, 0.09, 0.40, 0.60, 0.012) for s in (-1, 1)], DW, 0.0170, 420)
    m.add(U(*[U(cap((x, y - 0.10, -0.78), (x, y - 0.10, -0.90), 0.020, 0.016), cap((x, y - 0.10, -0.885), (x, y - 0.155, -0.895), 0.016, 0.013), cap((x - 0.030, y - 0.060, -0.86), (x + 0.030, y - 0.060, -0.86), 0.010, 0.010), cap((x, y - 0.10, -0.86), (x, y - 0.06, -0.86), 0.010, 0.010)) for x, y in P]), BR, None, 0.0100, 900)
    m.bake(reach=0.35, ground=0.0).save()


def rm_dartboard():
    m = Model("rm_dartboard")
    m.add(cyl((0, 0, -0.030), 0.36, 0.030, 0.008, "z"), DW, None, 0.0130, 360)
    ang = lambda p: np.floor((np.arctan2(p[:, 0], p[:, 1]) / math.tau * 12 + 0.5)) % 2
    rad = lambda p: np.hypot(p[:, 0], p[:, 1])
    disc = lambda z, r0, r1: F(lambda p: np.maximum(np.maximum(rad(p) - r1, r0 - rad(p)), np.abs(p[:, 2] + z) - 0.006))
    m.add(both(disc(0.063, 0.075, 0.285), F(lambda p: np.where(ang(p) > 0.5, -0.02, 0.02))), LN, None, 0.0090, 900)
    m.add(both(disc(0.063, 0.075, 0.285), F(lambda p: np.where(ang(p) > 0.5, 0.02, -0.02))), BK, None, 0.0090, 900, tone=flat(1.4))
    m.add(U(disc(0.066, 0.150, 0.172), disc(0.066, 0.270, 0.296), disc(0.067, 0.0, 0.034)), RD, None, 0.0085, 900)
    m.add(disc(0.065, 0.034, 0.080), GN, None, 0.0085, 260)
    m.bake(reach=0.08).save()


def rm_dart():
    """Point at nought, tail at +z."""
    m = Model("rm_dart")
    m.add(cap((0, 0, 0), (0, 0, 0.075), 0.0045, 0.006), IR, None, 0.0045, 60)
    m.add(cyl((0, 0, 0.115), 0.0145, 0.042, 0.005, "z"), BR, None, 0.0055, 120)
    m.add(cap((0, 0, 0.155), (0, 0, 0.225), 0.006, 0.006), WD, None, 0.0050, 60)
    m.add(U(b(0, 0, 0.225, 0.080, 0.005, 0.075, 0.002), b(0, 0, 0.225, 0.005, 0.080, 0.075, 0.002)), RD, None, 0.0040, 200)
    m.bake(reach=0.05).save()


def rm_squeeze():
    """A squeezebox. It's always about to start."""
    m = Model("rm_squeeze")
    hx = lambda x, r, h: ext((x, 0, 0), [(r * math.sin(a), r * math.cos(a)) for a in np.arange(6) * math.tau / 6], h, 0.006, "x")
    m.add(U(hx(-0.155, 0.110, 0.030), hx(0.155, 0.110, 0.030)), DW, None, 0.0095, 520)
    m.add(both(hx(0, 0.100, 0.130), F(lambda p: 0.0 * p[:, 0] - 1)).plus(lambda p: 0.014 * np.abs(((p[:, 0] * 26) % 1.0) * 2 - 1)), RD, None, 0.0085, 900, tone=lambda p: 0.80 + 0.36 * np.abs(((p[:, 0] * 26) % 1.0) * 2 - 1))
    m.add(U(*[ell((s * 0.188, 0.055 * math.sin(a), 0.055 * math.cos(a)), 0.011) for s in (-1, 1) for a in np.arange(5) * math.tau / 5]), LN, None, 0.0060, 360)
    m.bake(reach=0.08).save()


# ------------------------------------------------------------------ on the floor

def _woven(p, r0):
    return np.sin(r0 * 72)


def rm_rug():
    """Everybody's old shirts, going round and round."""
    m = Model("rm_rug")
    rr = lambda p: np.hypot(p[:, 0] / 1.30, p[:, 2] / 0.90)
    ring = lambda p: np.floor(rr(p) * 9.0)
    body = lambda p: np.maximum(np.maximum((rr(p) - 1.0) * 0.9, np.abs(p[:, 1] - 0.012) - 0.012 - 0.007 * np.abs(np.sin(rr(p) * 9 * math.pi))), -p[:, 1] + 0.001)
    for s, ks in ((CL, (0, 3, 6)), (C2, (1, 4, 7)), (LN, (2, 5)), (RD, (8,))):
        m.add(both(F(body), F(lambda p, ks=ks: np.where(np.isin(ring(p), ks), -0.02, 0.02))), s, None, 0.0165, 900, tone=lambda p: 0.90 + 0.16 * np.sin(np.arctan2(p[:, 0] / 1.3, p[:, 2] / 0.9) * (ring(p) + 1) * 11))
    m.bake(reach=0.05).save()


def rm_rug2():
    """Came off a ship. The ship didn't mind, by then."""
    m = Model("rm_rug2")
    W, D = 1.40, 0.95
    q = lambda p: np.maximum(np.abs(p[:, 0]) - W, np.abs(p[:, 2]) - D)
    slab = b(0, 0.012, 0, W * 2, 0.024, D * 2, 0.008)
    dia = lambda p: np.abs(((p[:, 0] / 0.56 + 40.5) % 1.0) - 0.5) + np.abs(((p[:, 2] / 0.56 + 40.5) % 1.0) - 0.5)
    where = lambda c: F(lambda p: np.where(c(p), -0.02, 0.02))
    edge = lambda p: -q(p)
    A = lambda p: (edge(p) > 0.05) & (edge(p) < 0.15)
    B = lambda p: (edge(p) > 0.20) & (dia(p) < 0.24)
    C = lambda p: (edge(p) > 0.20) & (dia(p) < 0.10)
    for s, c in ((C2, lambda p: A(p) | (B(p) & ~C(p))), (LN, lambda p: C(p) | ((edge(p) > 0.165) & (edge(p) < 0.195))), (CL, lambda p: ~(A(p) | B(p) | ((edge(p) > 0.165) & (edge(p) < 0.195))))):
        m.add(both(slab, where(c)), s, None, 0.0170, 1300, tone=lambda p: 0.93 + 0.08 * np.sin(p[:, 0] * 170) * np.sin(p[:, 2] * 90))
    bits(m, [b(s * (W + 0.045), 0.008, z, 0.10, 0.010, 0.018, 0.004) for s in (-1, 1) for z in np.linspace(-D + 0.04, D - 0.04, 18)], LN, 0.0090, 700)
    m.bake(reach=0.05).save()


def rm_skin():
    """It was a very large sheep. It died of being old. Everyone's keen you know that."""
    m = Model("rm_skin")
    o = [(0, 0.98), (0.16, 0.92), (0.24, 0.66), (0.62, 0.74), (0.70, 0.60), (0.46, 0.36), (0.44, -0.20), (0.74, -0.50), (0.66, -0.70), (0.30, -0.62), (0.10, -0.80), (0, -0.95)]
    o = o + [(-x, y) for x, y in reversed(o[1:-1])]
    m.add(ext((0, 0.022, 0), o, 0.020, 0.020, "y").plus(lambda p: 0.012 * np.sin(p[:, 0] * 46 + np.sin(p[:, 2] * 19)) * np.sin(p[:, 2] * 43)), LN, None, 0.0200, 1500, tone=lambda p: 0.90 + 0.14 * np.sin(p[:, 0] * 23) * np.sin(p[:, 2] * 21))
    m.bake(reach=0.06).save()


def rm_basket():
    m = Model("rm_basket")
    bk = cut(rev((0, 0, 0), [(0, 0), (0.17, 0), (0.24, 0.22), (0, 0.22)], 0.01), rev((0, 0.03, 0), [(0, 0), (0.15, 0), (0.225, 0.22), (0, 0.22)], 0.004))
    m.add(bk.plus(lambda p: 0.006 * np.sin(np.arctan2(p[:, 0], p[:, 2]) * 18) * np.sin(p[:, 1] * 95)), WD, None, 0.0110, 900, tone=lambda p: 0.95 + 0.14 * np.sin(np.arctan2(p[:, 0], p[:, 2]) * 18) * np.sin(p[:, 1] * 95))
    ball = lambda c, r, k: ell(c, r).plus(lambda p: 0.005 * np.sin((p[:, 0] * k + p[:, 1] * 60 + p[:, 2] * 33)))
    m.add(ball((-0.07, 0.20, 0.03), 0.095, 80), CL, None, 0.0100, 300)
    m.add(ball((0.09, 0.19, 0.05), 0.085, 50), C2, None, 0.0100, 300)
    m.add(ball((0.02, 0.21, -0.09), 0.090, 95), RD, None, 0.0100, 300)
    m.add(U(cap((-0.02, 0.18, 0.02), (0.16, 0.44, -0.06), 0.007, 0.006), cap((0.04, 0.18, -0.02), (-0.10, 0.45, -0.04), 0.007, 0.006), ell((0.16, 0.45, -0.06), 0.013), ell((-0.10, 0.46, -0.04), 0.013)), DW, None, 0.0065, 240)
    m.bake(reach=0.15, ground=0.0).save()


def rm_wheelspin():
    """A spinning wheel. Nobody in here's been to sleep because of it yet."""
    m = Model("rm_wheelspin")
    m.add(tor((-0.20, 0.72, 0), 0.40, 0.024, "z", None, (1.0, 1.4)), WD, None, 0.0130, 620)
    m.add(U(*[cap((-0.20, 0.72, 0), (-0.20 + 0.39 * math.sin(a), 0.72 + 0.39 * math.cos(a), 0), 0.012, 0.010) for a in np.arange(10) * math.tau / 10], cyl((-0.20, 0.72, 0), 0.05, 0.06, 0.01, "z")), DW, None, 0.0095, 900)
    bits(m, [box((0.06, 0.40, 0), (0.46, 0.026, 0.085), 0.010, (0, 0, -9)), cap((-0.20, 0.72, -0.075), (-0.14, 0.42, -0.07), 0.020, 0.024), cap((-0.20, 0.72, 0.075), (-0.14, 0.42, 0.07), 0.020, 0.024), cap((0.38, 0.36, 0.0), (0.38, 0.86, 0.0), 0.022, 0.017)] + [cap((x, 0.40, z * 0.05), (x * 1.18, 0.0, z * 0.20), 0.021, 0.017) for x, z in ((-0.28, 1), (-0.28, -1), (0.42, 0))], DW, 0.0120, 760)
    m.add(ell((0.38, 0.98, 0), (0.065, 0.15, 0.065)).plus(lambda p: 0.010 * np.sin(p[:, 1] * 50) * np.sin(p[:, 0] * 60)), LN, None, 0.0110, 300)
    m.bake(reach=0.25, ground=0.0).save()


def rm_plant():
    m = Model("rm_plant")
    m.add(cut(rev((0, 0, 0), [(0, 0), (0.095, 0), (0.135, 0.20), (0.150, 0.20), (0.150, 0.235), (0, 0.235)], 0.006), cyl((0, 0.26, 0), 0.120, 0.05)), GZ, None, 0.0110, 420)
    m.add(cyl((0, 0.205, 0), 0.118, 0.012), BK, None, 0.0120, 90)
    r = np.random.default_rng(8)
    lf = []
    for k in range(13):
        a, o, h = k * 2.39996, r.uniform(0.12, 0.26), r.uniform(0.30, 0.56)
        lf.append(lock([(0.02 * math.sin(a), 0.20, 0.02 * math.cos(a)), (o * 0.55 * math.sin(a), 0.20 + h * 0.75, o * 0.55 * math.cos(a)), (o * math.sin(a), 0.20 + h * 0.92, o * math.cos(a)), (o * 1.30 * math.sin(a), 0.20 + h * 0.72, o * 1.30 * math.cos(a))], [0.012, 0.013, 0.058, 0.010], 0.26, (math.sin(a), 0.9, math.cos(a)), 14))
    bits(m, lf, LF, 0.0090, 3000, amount=0.2)
    m.bake(reach=0.2, ground=0.0).save()


def rm_boots():
    m = Model("rm_boots")
    bt = lambda x, a, l: U(lock([(0, 0.34, 0.05), (0, 0.18, 0.045), (0, 0.07, 0.03)], [0.066, 0.058, 0.060], n=8), lock([(0, 0.06, 0.04), (0, 0.055, -0.06), (0, 0.045, -0.145)], [0.058, 0.060, 0.050], n=8), k=0.03).rot((0, a, l)).move((x, 0, 0))
    m.add(both(cut(U(bt(-0.10, 6, 0), bt(0.11, -14, 0)), U(cyl((-0.10, 0.36, 0.05), 0.048, 0.10), cyl((0.10, 0.36, 0.05), 0.048, 0.10))), above(0.0)), CL, None, 0.0115, 900)
    m.add(both(U(bt(-0.10, 6, 0), bt(0.11, -14, 0)).grow(0.006), F(lambda p: p[:, 1] - 0.022)), BK, None, 0.0110, 300)
    m.bake(reach=0.15, ground=0.0).save()


def rm_broom():
    m = Model("rm_broom")
    m.add(cap((0, 0.40, 0), (0, 1.62, 0), 0.017, 0.015), WD, None, 0.0110, 160)
    st = [lock([(0.02 * math.sin(a) * f, 0.44, 0.02 * math.cos(a) * f), (0.05 * math.sin(a) * f, 0.26, 0.04 * math.cos(a) * f), (0.125 * math.sin(a) * f, 0.01, 0.075 * math.cos(a) * f)], [0.014, 0.020, 0.013], n=7) for f in (0.5, 1.0) for a in np.arange(9) * math.tau / 9]
    bits(m, st, PP, 0.0110, 900, base=0.80)
    m.add(tor((0, 0.375, 0), 0.040, 0.014), RD, None, 0.0090, 120)
    m.bake(reach=0.15, ground=0.0).save()


def rm_horse():
    """A rocking horse. It has seen some things, and gone backwards and forwards over them."""
    m = Model("rm_horse")
    bd = U(ell((0, 0.52, 0.02), (0.105, 0.115, 0.23)), lock([(0, 0.56, -0.15), (0, 0.74, -0.24), (0, 0.84, -0.28)], [0.085, 0.062, 0.058], n=8), lock([(0, 0.86, -0.27), (0, 0.80, -0.38), (0, 0.76, -0.43)], [0.062, 0.050, 0.040], n=7), k=0.035)
    bd = bd | U(*[cap((s * 0.03, 0.89, -0.25), (s * 0.04, 0.96, -0.24), 0.020, 0.007) for s in (-1, 1)])
    m.add(bd, LN, None, 0.0125, 760)
    m.add(U(*[cap((s * 0.065, 0.46, z), (s * 0.115, 0.12, z * 1.45), 0.036, 0.024) for s in (-1, 1) for z in (-0.15, 0.17)]), LN, None, 0.0110, 420)
    m.add(U(*[lock([(s * 0.125, 0.20, -0.48), (s * 0.125, 0.065, -0.26), (s * 0.125, 0.030, 0.0), (s * 0.125, 0.065, 0.28), (s * 0.125, 0.20, 0.50)], [0.022, 0.026, 0.022], 0.7, (1, 0, 0), 14) for s in (-1, 1)], cap((-0.12, 0.10, -0.22), (0.12, 0.10, -0.22), 0.016, 0.016), cap((-0.12, 0.10, 0.26), (0.12, 0.10, 0.26), 0.016, 0.016)), GZ, None, 0.0110, 900)
    m.add(U(lock([(0, 0.92, -0.25), (0, 0.80, -0.165), (0, 0.66, -0.10)], [0.020, 0.030, 0.018], 0.5, (1, 0, 0), 9), lock([(0, 0.57, 0.23), (0, 0.55, 0.36), (0, 0.36, 0.40)], [0.018, 0.032, 0.010], n=9)), DW, None, 0.0105, 360)
    m.add(U(ell((0, 0.625, 0.02), (0.080, 0.030, 0.105)), tor((0, 0.52, 0.02), 0.118, 0.012, "z", None, (0.92, 1))), RD, None, 0.0100, 420)
    m.add(ell((0.047, 0.845, -0.315), 0.012), BK, None, 0.0060, 60, mirror=True)
    m.bake(reach=0.25, ground=0.0).save()


def rm_blocks():
    m = Model("rm_blocks")
    for x, y, z, a, s in ((0, 0.07, 0, 12, RD), (0.17, 0.07, 0.03, -20, GZ), (0.08, 0.21, 0.01, 30, C2), (-0.21, 0.07, 0.12, 40, GN), (0.02, 0.07, 0.22, 5, PP)):
        m.add(b(x, y, z, 0.135, 0.135, 0.135, 0.014, (0, a, 0)), s, None, 0.0110, 160)
    m.bake(reach=0.12, ground=0.0).save()


def rm_ladder():
    m = Model("rm_ladder")
    bits(m, [b(s * 0.27, 1.35, 0, 0.065, 2.70, 0.065, 0.012) for s in (-1, 1)] + [cap((-0.27, 0.32 + 0.52 * k, 0), (0.27, 0.32 + 0.52 * k, 0), 0.024, 0.024) for k in range(4)], WD, 0.0160, 760)
    m.bake(reach=0.2, ground=0.0).save()


# ------------------------------------------------------------------ work

def rm_workbench():
    m = Model("rm_workbench")
    bits(m, [b(0, 0.86, z, 2.0, 0.085, 0.215, 0.012) for z in (-0.14, -0.36, -0.58)], WD, 0.0190, 620)
    bits(m, [b(sx * 0.88, 0.41, z, 0.11, 0.82, 0.11, 0.014) for sx in (-1, 1) for z in (-0.12, -0.60)] + [b(0, 0.26, -0.36, 1.76, 0.045, 0.50), b(0, 0.76, -0.62, 1.76, 0.11, 0.05)], DW, 0.0180, 760)
    m.add(U(b(-0.72, 0.80, -0.735, 0.26, 0.20, 0.07, 0.014), cap((-0.72, 0.76, -0.69), (-0.72, 0.76, -0.86), 0.022, 0.022), cap((-0.80, 0.70, -0.865), (-0.64, 0.82, -0.865), 0.011, 0.011)), IR, None, 0.0130, 420)
    m.add(U(b(0.10, 0.945, -0.36, 0.27, 0.075, 0.075, 0.012), b(0.19, 1.00, -0.36, 0.045, 0.07, 0.03, 0.01), ell((0.00, 0.995, -0.36), 0.026)), DW, None, 0.0100, 360, tone=flat(1.2))
    m.add(U(cap((0.46, 0.925, -0.20), (0.46, 0.925, -0.42), 0.014, 0.014), b(0.46, 0.935, -0.45, 0.13, 0.055, 0.055, 0.01), box((0.70, 0.915, -0.36), (0.018, 0.006, 0.20), 0.004, (0, 24, 0)), box((-0.30, 0.915, -0.28), (0.14, 0.005, 0.050), 0.003, (0, -16, 0))), IR, None, 0.0090, 520, tone=flat(1.4))
    r = np.random.default_rng(4)
    curl = [tor((r.uniform(-0.55, 0.9), r.choice([0.925, 0.02, 0.02]), r.uniform(-0.75, -0.12)), 0.028, 0.0075, "x", (0, r.uniform(0, 180), 0)) for _ in range(16)]
    m.add(U(*curl), PP, None, 0.0070, 1100)
    m.bake(reach=0.35, ground=0.0).save()


def rm_rockets():
    """Stand well back. No, further than that."""
    m = Model("rm_rockets")
    bits(m, [b(0, 0.60, -0.30, 1.30, 0.05, 0.10), b(0, 0.12, -0.30, 1.30, 0.07, 0.40), *[b(s * 0.62, 0.40, -0.30, 0.07, 0.80, 0.09) for s in (-1, 1)]], DW, 0.0170, 420)
    for k, (s, h) in enumerate(((RD, 0.42), (GZ, 0.34), (PP, 0.50), (GN, 0.38), (RD, 0.46))):
        x = -0.46 + 0.23 * k
        m.add(cyl((x, 0.72 + h * 0.4, -0.30), 0.058, h * 0.5, 0.006, "y", (0, 0, (k - 2) * 1.5)), s, None, 0.0100, 260, tone=lambda p: 0.84 + 0.34 * (np.sin(p[:, 1] * 34 + p[:, 0] * 30) > 0))
        m.add(cyl((x, 0.72 + h * 0.9 + 0.075, -0.30), 0.074, 0.075, 0.004, rad2=0.004), [GZ, RD, RD, PP, GN][k], None, 0.0100, 160)
        m.add(cap((x + 0.055, 0.17, -0.275), (x + 0.055, 0.95, -0.275), 0.008, 0.008), WD, None, 0.0080, 90)
        m.add(lock([(x, 0.70, -0.30), (x - 0.02, 0.66, -0.35), (x + 0.02, 0.62, -0.38)], [0.006, 0.005], n=7), LN, None, 0.0060, 90)
    m.bake(reach=0.2, ground=0.0).save()


def rm_lever():
    """There's a sign. There's always a sign."""
    m = Model("rm_lever")
    m.add(U(b(0, 0.40, 0, 0.44, 0.80, 0.34, 0.03), b(0, 0.05, 0, 0.60, 0.10, 0.50, 0.02)), IR, None, 0.0170, 420)
    m.add(U(tor((0, 0.815, 0), 0.115, 0.024), b(0, 0.55, -0.178, 0.30, 0.20, 0.016, 0.006)), BR, None, 0.0105, 420)
    m.add(both(ell((0, 0.82, 0), (0.100, 0.085, 0.100)), above(0.80)), RD, None, 0.0100, 260, tone=flat(1.15))
    m.add(U(*[ell((sx * 0.185, y, -0.172), 0.016) for sx in (-1, 1) for y in (0.14, 0.72)]), BR, None, 0.0080, 200)
    m.bake(reach=0.25, ground=0.0).save()


def rm_millstone():
    """The bottom one stays put. That's its whole job, and it's proud of it."""
    m = Model("rm_millstone")
    bits(m, [cyl((0, 0.30, 0), 0.92, 0.30, 0.02)], WD, 0.0240, 520, base=0.9)
    m.add(U(tor((0, 0.12, 0), 0.925, 0.022), tor((0, 0.50, 0), 0.925, 0.022)), IR, None, 0.0180, 620)
    m.add(cyl((0, 0.70, 0), 0.80, 0.105, 0.025), ST, None, 0.0220, 1500, tone=lambda p: 0.9 + 0.08 * np.sin(np.arctan2(p[:, 0], p[:, 2]) * 24))
    m.add(tor((0, 0.615, 0), 0.86, 0.045), PP, None, 0.0200, 1100, tone=lambda p: 1.0 + 0.10 * np.sin(p[:, 0] * 25) * np.sin(p[:, 2] * 21))
    m.bake(reach=0.35, ground=0.0).save()


def rm_runner():
    """The top one does all the going round."""
    m = Model("rm_runner")
    st = cut(cyl((0, 0.10, 0), 0.76, 0.10, 0.025), cyl((0, 0.10, 0), 0.13, 0.3))
    m.add(st.plus(lambda p: 0.007 * np.sin(p[:, 0] * 28) * np.sin(p[:, 2] * 33) + 0.010 * (np.sin(np.arctan2(p[:, 0], p[:, 2]) * 8) > 0.93) * (p[:, 1] > 0.17)), ST, None, 0.0200, 900, tone=lambda p: 1.0 + 0.10 * np.sin(np.arctan2(p[:, 0], p[:, 2]) * 16))
    m.add(U(b(0, 0.215, 0, 0.62, 0.045, 0.10, 0.01), tor((0, 0.10, 0), 0.765, 0.018)), IR, None, 0.0170, 760)
    m.add(cyl((0, 1.55, 0), 0.085, 1.35, 0.01), IR, None, 0.0260, 320, lo=(-0.2, 0.1, -0.2), hi=(0.2, 3.1, 0.2))
    m.bake(reach=0.25).save()


def rm_hopper():
    m = Model("rm_hopper")
    fn = lambda g: F(lambda p: np.maximum(np.maximum(np.abs(p[:, 0]), np.abs(p[:, 2])) - (0.11 + 0.34 * np.clip((p[:, 1] - 0.0) / 0.5, 0, 1)) - g, np.abs(p[:, 1] - 0.25) - 0.25) * 0.8)
    m.add(cut(fn(0.0), fn(-0.035).move((0, 0.03, 0))), WD, None, 0.0170, 760, tone=lambda p: 0.92 + grain(p) + 0.05 * (np.sin(p[:, 1] * 38) > 0))
    m.add(both(fn(-0.03), F(lambda p: np.abs(p[:, 1] - 0.36 - 0.05 * np.sin(p[:, 0] * 7)) - 0.03)), PP, None, 0.0170, 260)
    m.add(U(*[cap((sx * 0.40, 0.42, sz * 0.40), (sx * 0.46, -0.98, sz * 0.46), 0.030, 0.034) for sx in (-1, 1) for sz in (-1, 1)]), DW, None, 0.0170, 420)
    m.bake(reach=0.3).save()


def rm_lens():
    """What makes a small flame into a big one. You can see your face in it, forty times."""
    m = Model("rm_lens")
    f = rev((0, 0, 0), [(0, 0), (0.42, 0), (0.60, 0.42), (0.62, 0.70), (0.60, 0.98), (0.42, 1.40), (0, 1.40)], 0.02)
    m.add(f.plus(lambda p: 0.022 * np.abs(((p[:, 1] * 10.5) % 1.0) * 2 - 1)), GL, None, 0.0190, 2200, tone=lambda p: 0.50 + 0.34 * np.abs(((p[:, 1] * 10.5) % 1.0) * 2 - 1) + 0.40 * np.exp(-((p[:, 1] - 0.70) * 4.5) ** 2))
    ribs = [lock([(0.44 * math.sin(a), 0.0, 0.44 * math.cos(a)), (0.66 * math.sin(a), 0.42, 0.66 * math.cos(a)), (0.68 * math.sin(a), 0.98, 0.68 * math.cos(a)), (0.44 * math.sin(a), 1.42, 0.44 * math.cos(a))], [0.020, 0.020], n=12) for a in np.arange(8) * math.tau / 8]
    m.add(U(*ribs, tor((0, 0.0, 0), 0.46, 0.035), tor((0, 1.42, 0), 0.46, 0.030), tor((0, 0.70, 0), 0.665, 0.020), ell((0, 1.50, 0), (0.09, 0.10, 0.09))), BR, None, 0.0150, 2200)
    m.add(U(cyl((0, -0.30, 0), 0.30, 0.27, 0.02), cyl((0, -0.08, 0), 0.50, 0.045, 0.012), cyl((0, -0.56, 0), 0.48, 0.05, 0.02)), IR, None, 0.0190, 620)
    m.bake(reach=0.25).save()


# ------------------------------------------------------------------ things people give you

def rm_shipbottle():
    """A ship in a bottle. It's in there on purpose."""
    m = Model("rm_shipbottle")
    bits(m, [b(-0.13, 0.025, 0, 0.040, 0.060, 0.15), b(0.13, 0.025, 0, 0.040, 0.060, 0.15), b(0, 0.010, 0, 0.36, 0.020, 0.10)], DW, 0.0085, 320)
    m.add(both(ell((0, 0.115, 0), (0.175, 0.080, 0.080)), F(lambda p: p[:, 1] - 0.085)), GZ, None, 0.0085, 320, tone=lambda p: 1.0 + 0.2 * np.sin(p[:, 0] * 80))
    m.add(lock([(-0.10, 0.100, 0), (0.0, 0.088, 0), (0.105, 0.108, 0)], [0.010, 0.026, 0.006], n=9), WD, None, 0.0065, 160)
    m.add(U(cap((-0.02, 0.10, 0), (-0.02, 0.185, 0), 0.0035, 0.003), cap((0.045, 0.10, 0), (0.045, 0.170, 0), 0.0035, 0.003)), DW, None, 0.0040, 90)
    m.add(U(b(-0.02, 0.150, -0.004, 0.066, 0.050, 0.005, 0.002), b(0.045, 0.142, -0.004, 0.050, 0.040, 0.005, 0.002)), LN, None, 0.0045, 120)
    m.add(U(tor((0.232, 0.115, 0), 0.026, 0.009, "x"), cap((0.238, 0.115, 0), (0.27, 0.115, 0), 0.020, 0.017)), WD, None, 0.0065, 220, tone=flat(1.2))
    m.add(lock([(-0.15, 0.165, -0.045), (-0.03, 0.203, -0.040), (0.09, 0.190, -0.040)], [0.003, 0.0065, 0.003], n=10), LN, None, 0.0050, 120, tone=flat(1.2))
    m.bake(reach=0.06, ground=0.0).save()


def rm_starter():
    """Kevin."""
    m = Model("rm_starter")
    m.add(both(cut(cyl((0, 0.115, 0), 0.090, 0.110, 0.014), cyl((0, 0.13, 0), 0.080, 0.12)), F(lambda p: np.where((p[:, 1] < 0.02) | (np.sin(np.arctan2(p[:, 0], p[:, 2]) * 3) > 0.90), -0.01, 0.01))), BT, None, 0.0065, 520, tone=flat(1.2), lo=(-0.12, -0.02, -0.12), hi=(0.12, 0.26, 0.12))
    m.add(cyl((0, 0.080, 0), 0.079, 0.066, 0.01).plus(lambda p: 0.004 * np.sin(p[:, 0] * 90) * np.sin(p[:, 1] * 80)), PP, None, 0.0090, 260)
    top = U(ell((0, 0.165, 0), (0.084, 0.060, 0.084)), ell((0.055, 0.215, -0.045), (0.042, 0.035, 0.040)), ell((-0.045, 0.225, 0.02), (0.045, 0.036, 0.042)), lock([(0.07, 0.21, -0.07), (0.105, 0.16, -0.085), (0.108, 0.08, -0.080)], [0.022, 0.017, 0.012], n=8), k=0.02)
    m.add(top, PP, None, 0.0085, 520, tone=flat(1.08))
    m.add(cyl((0.012, 0.268, -0.01), 0.075, 0.012, 0.004, "y", (9, 0, -12)), CL, None, 0.0085, 160, tone=lambda p: 0.8 + 0.4 * ((np.floor(p[:, 0] * 40) + np.floor(p[:, 2] * 40)) % 2))
    m.add(b(0, 0.085, -0.092, 0.100, 0.050, 0.010, 0.003), LN, None, 0.0050, 90, lo=(-0.08, 0.03, -0.12), hi=(0.08, 0.14, -0.06))
    m.bake(reach=0.08, ground=0.0).save()


def rm_tankard():
    """The good one. It lives behind the bar. It HAS lived behind the bar."""
    m = Model("rm_tankard")
    m.add(cut(cyl((0, 0.115, 0), 0.082, 0.110, 0.006, rad2=0.070), cyl((0, 0.15, 0), 0.062, 0.10)), BR, None, 0.0080, 620, tone=lambda p: 1.0 + 0.10 * np.sin(np.arctan2(p[:, 0], p[:, 2]) * 14))
    m.add(U(tor((0, 0.012, 0), 0.086, 0.010), tor((0, 0.222, 0), 0.071, 0.007), tor((0, 0.115, 0), 0.078, 0.006), lock([(0.070, 0.195, 0), (0.150, 0.190, 0), (0.150, 0.075, 0), (0.078, 0.055, 0)], [0.011, 0.012], n=12)), BR, None, 0.0070, 620, tone=flat(0.86))
    m.add(ell((0, 0.120, -0.076), (0.030, 0.032, 0.012)), RD, None, 0.0065, 120)
    m.bake(reach=0.1, ground=0.0).save()


def rm_bust():
    """It's you. It's you if you'd swallowed something."""
    m = Model("rm_bust")
    m.add(U(cyl((0, 0.040, 0), 0.115, 0.040, 0.010), cyl((0, 0.095, 0), 0.080, 0.020, 0.008)), DW, None, 0.0095, 320)
    hd = U(ell((0, 0.335, 0), (0.112, 0.128, 0.115)), cyl((0, 0.190, 0.005), 0.050, 0.070, 0.02), ell((0, 0.150, 0.0), (0.145, 0.060, 0.085)), k=0.025)
    hd = U(hd, ell((0, 0.325, -0.115), (0.026, 0.030, 0.030)), *[ell((s * 0.116, 0.330, 0.0), (0.018, 0.032, 0.024)) for s in (-1, 1)], k=0.010)
    hd = cut(hd, U(*[ell((s * 0.044, 0.360, -0.108), (0.020, 0.024, 0.016)) for s in (-1, 1)], lock([(-0.050, 0.262, -0.098), (0.0, 0.240, -0.108), (0.050, 0.268, -0.098)], [0.007, 0.011, 0.007], n=9)), 0.004)
    m.add(hd.plus(lambda p: 0.0016 * np.sin(p[:, 1] * 160 + 2 * np.sin(p[:, 0] * 30))), WD, None, 0.0070, 1500, tone=lambda p: 1.0 + 0.07 * np.sin(p[:, 1] * 160 + 2 * np.sin(p[:, 0] * 30)))
    m.add(U(cyl((0, 0.432, 0.0), 0.165, 0.009, 0.005, "y", (-6, 0, 5)), both(ell((0, 0.440, 0.004), (0.105, 0.085, 0.108)), above(0.435)), k=0.008), WD, None, 0.0080, 620, tone=flat(0.84))
    m.bake(reach=0.1, ground=0.0).save()


def rm_firework():
    """Nearly safe."""
    m = Model("rm_firework")
    m.add(cyl((0, 0.14, 0), 0.075, 0.14, 0.006, rad2=0.052), RD, None, 0.0090, 320, tone=lambda p: 0.80 + 0.40 * (np.sin(p[:, 1] * 50 + np.arctan2(p[:, 0], p[:, 2]) * 2) > 0))
    m.add(U(cyl((0, 0.012, 0), 0.105, 0.012, 0.005), tor((0, 0.275, 0), 0.052, 0.009)), BR, None, 0.0080, 260)
    m.add(lock([(0, 0.27, 0), (0.02, 0.32, 0.0), (0.055, 0.345, 0.01)], [0.006, 0.005], n=8), LN, None, 0.0055, 100)
    m.bake(reach=0.1, ground=0.0).save()


def rm_cosy():
    """A tea cosy in the shape of a goat. Or a goat, in the shape of a tea cosy."""
    m = Model("rm_cosy")
    kn = lambda p: 0.0050 * np.sin(np.arctan2(p[:, 0], p[:, 2]) * 30) * np.sin(p[:, 1] * 150)
    m.add(both(ell((0, 0.075, 0), (0.150, 0.155, 0.150)), above(0.0)).plus(kn), LN, None, 0.0090, 900, tone=lambda p: 0.92 + 0.14 * np.sin(np.arctan2(p[:, 0], p[:, 2]) * 30) * np.sin(p[:, 1] * 150))
    m.add(U(ell((0, 0.235, -0.115), (0.062, 0.058, 0.080)), ell((0, 0.215, -0.170), (0.040, 0.036, 0.045)), k=0.02).plus(lambda p: 0.003 * np.sin(p[:, 0] * 150) * np.sin(p[:, 1] * 140)), LN, None, 0.0080, 520)
    m.add(U(*[lock([(s * 0.035, 0.280, -0.095), (s * 0.060, 0.335, -0.060), (s * 0.085, 0.345, -0.010)], [0.016, 0.012, 0.005], n=8) for s in (-1, 1)]), WD, None, 0.0070, 260)
    m.add(U(*[ell((s * 0.085, 0.235, -0.095), (0.040, 0.012, 0.020), (0, 0, s * -20)) for s in (-1, 1)], ell((0, 0.165, -0.175), (0.016, 0.035, 0.012))), C2, None, 0.0065, 260)
    m.add(U(*[ell((s * 0.030, 0.250, -0.178), 0.009) for s in (-1, 1)]), BK, None, 0.0050, 90)
    m.add(tor((0, 0.150, -0.055), 0.090, 0.018, "z", (-35, 0, 0)), RD, None, 0.0085, 320)
    m.add(ell((0, 0.13, 0.150), (0.028, 0.032, 0.028)), LN, None, 0.0080, 90, tone=flat(1.1))
    m.bake(reach=0.1, ground=0.0).save()


def rm_frame():
    """Empty. What goes in it goes in it: 0.56 by 0.42, at z = -0.022."""
    m = Model("rm_frame")
    bits(m, [b(0, 0.245, -0.022, 0.68, 0.070, 0.044, 0.012), b(0, -0.245, -0.022, 0.68, 0.070, 0.044, 0.012), b(-0.310, 0, -0.022, 0.070, 0.50, 0.044, 0.012), b(0.310, 0, -0.022, 0.070, 0.50, 0.044, 0.012)], WD, 0.0100, 460)
    m.add(U(*[ell((sx * 0.31, sy * 0.245, -0.044), (0.030, 0.030, 0.012)) for sx in (-1, 1) for sy in (-1, 1)]), BR, None, 0.0080, 200)
    m.bake(reach=0.08).save()


def rm_cushion():
    """Bitten. You can see where they started."""
    m = Model("rm_cushion")
    f = box((0, 0.105, 0), (0.205, 0.085, 0.205), 0.075).plus(lambda p: -0.030 * np.maximum(1 - (p[:, 0] ** 2 + p[:, 2] ** 2) * 16, 0) + 0.010 * np.sin(p[:, 0] * 22) * np.sin(p[:, 2] * 20))
    bite = U(*[ell((0.235 + 0.02 * (k % 2), 0.09, -0.10 + 0.062 * k), 0.052) for k in range(4)])
    m.add(cut(f, bite), CL, None, 0.0110, 760, tone=lambda p: 0.82 + 0.30 * ((np.floor(p[:, 0] * 11 + 40.5) + np.floor(p[:, 2] * 11 + 40.5)) % 2))
    m.add(U(*[ell((0.195 + 0.01 * k, 0.095 + 0.012 * (k % 2), -0.085 + 0.055 * k), 0.032).plus(lambda p: 0.008 * np.sin(p[:, 0] * 90) * np.sin(p[:, 2] * 85)) for k in range(4)]), LN, None, 0.0090, 420)
    m.bake(reach=0.1, ground=0.0).save()


def rm_altimeter():
    m = Model("rm_altimeter")
    m.add(U(cyl((0, 0.20, 0), 0.165, 0.045, 0.012, "z"), b(0, 0.035, 0.0, 0.26, 0.070, 0.15, 0.016)), DW, None, 0.0100, 520)
    m.add(U(tor((0, 0.20, -0.046), 0.148, 0.016, "z"), ell((0, 0.375, 0), (0.022, 0.028, 0.022))), BR, None, 0.0085, 420)
    m.add(cyl((0, 0.20, -0.044), 0.138, 0.006, 0.0, "z"), PP, None, 0.0090, 200, tone=flat(1.08))
    m.add(U(*[box((0.112 * math.sin(a), 0.20 + 0.112 * math.cos(a), -0.053), (0.004, 0.013, 0.003), 0.001, (0, 0, -math.degrees(a))) for a in np.linspace(-2.3, 2.3, 9)]), BK, None, 0.0042, 320, lo=(-0.16, 0.04, -0.07), hi=(0.16, 0.36, -0.04))
    m.add(U(lock([(0, 0.20, -0.057), (-0.085, 0.125, -0.057)], [0.009, 0.003], n=5), ell((0, 0.20, -0.057), 0.013)), RD, None, 0.0050, 120)
    m.bake(reach=0.08, ground=0.0).save()


def rm_horn():
    """On its own little stand, because you can't put it down. That's how they get you."""
    m = Model("rm_horn")
    h = lock([(0.17, 0.27, 0), (0.09, 0.19, 0), (-0.03, 0.155, 0), (-0.14, 0.195, 0), (-0.20, 0.30, 0)], [0.066, 0.056, 0.042, 0.026, 0.008], n=18)
    m.add(cut(h, ell((0.215, 0.315, 0), (0.060, 0.055, 0.050), (0, 0, 42))), LN, None, 0.0085, 700, tone=lambda p: 0.70 + 0.44 * sm(-0.2, 0.1, p[:, 0]))
    m.add(U(tor((0.165, 0.265, 0), 0.066, 0.012, "x", (0, 0, 44)), tor((0.03, 0.163, 0), 0.050, 0.010, "x", (0, 0, 10)), ell((-0.203, 0.312, 0), 0.016)), BR, None, 0.0075, 520)
    m.add(U(b(0, 0.012, 0, 0.26, 0.024, 0.13, 0.008), *[lock([(x, 0.02, s * 0.04), (x, 0.11, s * 0.050), (x, 0.175, s * 0.058)], [0.014, 0.012], n=7) for x in (-0.085, 0.085) for s in (-1, 1)]), DW, None, 0.0080, 420)
    m.bake(reach=0.1, ground=0.0).save()


def rm_jar():
    """It hums, if you're nice about it."""
    m = Model("rm_jar")
    m.add(cyl((0, 0.115, 0), 0.080, 0.098, 0.03), GL, None, 0.0100, 420, tone=lambda p: 0.70 + 0.65 * np.exp(-((p[:, 1] - 0.10) * 12) ** 2))
    m.add(U(tor((0, 0.215, 0), 0.066, 0.012), tor((0, 0.016, 0), 0.074, 0.012), lock([(-0.066, 0.215, 0), (0, 0.345, 0), (0.066, 0.215, 0)], [0.007, 0.007], n=12)), BR, None, 0.0075, 460)
    m.add(cyl((0, 0.238, 0), 0.060, 0.020, 0.006), WD, None, 0.0085, 160)
    m.bake(reach=0.05, ground=0.0).save()


def rm_supper():
    """A tray with supper on it."""
    m = Model("rm_supper")
    m.add(cut(cyl((0, 0.018, 0), 0.155, 0.016, 0.008), cyl((0, 0.032, 0), 0.125, 0.012, 0.006)), LN, None, 0.0085, 320)
    m.add(ell((-0.03, 0.045, 0.02), (0.085, 0.036, 0.060)), WD, None, 0.0085, 260, tone=flat(0.9))
    m.add(U(*[ell((0.055 + 0.03 * math.sin(a), 0.036, -0.045 + 0.03 * math.cos(a)), 0.018) for a in (0, 1.3, 2.6, 3.9, 5.2)]), GN, None, 0.0070, 260)
    m.add(U(cap((0.22, 0.010, -0.09), (0.22, 0.010, 0.08), 0.008, 0.009), cap((-0.22, 0.010, -0.09), (-0.22, 0.010, 0.08), 0.008, 0.009)), BR, None, 0.0065, 160)
    m.bake(reach=0.1, ground=0.0).save()


# ------------------------------------------------------------------ and one from outside

def shroom_house():
    """Somebody's hollowed it out, very politely, and put in a front door. Door on -z."""
    m = Model("shroom_house")
    st = rev((0, 0, 0), [(0, -0.3), (1.50, -0.3), (1.42, 0.3), (1.12, 1.2), (1.02, 2.1), (1.20, 2.75), (0, 2.9)], 0.05).plus(lambda p: 0.030 * np.sin(np.arctan2(p[:, 0], p[:, 2]) * 7 + p[:, 1] * 1.4) + 0.020 * np.sin(np.arctan2(p[:, 0], p[:, 2]) * 17))
    m.add(st, LN, None, 0.0420, 1500, tone=lambda p: 0.78 + 0.24 * sm(-0.1, 1.6, p[:, 1]) + 0.05 * np.sin(np.arctan2(p[:, 0], p[:, 2]) * 17))
    cp = rev((0.10, 2.55, 0.05), [(0, 0.10), (1.3, 0.05), (2.40, -0.22), (2.55, -0.05), (2.35, 0.62), (1.55, 1.32), (0.60, 1.66), (0, 1.70)], 0.10, (0, 0, 5)).plus(lambda p: 0.05 * np.sin(p[:, 0] * 2.1 + 1) * np.sin(p[:, 2] * 1.9))
    big = {"lo": (-3.0, 1.6, -3.0), "hi": (3.2, 5.2, 3.2)}
    m.add(cp, RD, None, 0.0520, 2200, **big, tone=lambda p: 0.72 + 0.36 * sm(2.4, 4.0, p[:, 1]))
    r = np.random.default_rng(21)
    sp = []
    for k in range(15):
        a, e = k * 2.39996, 0.18 + 1.15 * math.sqrt((k + 0.5) / 15)
        d = np.array((math.sin(a) * math.sin(e), math.cos(e), math.cos(a) * math.sin(e)))
        o = np.array((0.12, 2.75, 0.05))
        t = hit(cp, tuple(o + d * 4.0), tuple(-d), 4.0)
        sp.append(ell(tuple(t), r.uniform(0.13, 0.30)))
    m.add(both(U(*sp), cp.grow(0.045)), LN, None, 0.0400, 1500, tone=flat(1.02), **big)
    m.add(both(rev((0.10, 2.42, 0.05), [(0, 0.12), (1.0, 0.12), (2.32, -0.10), (2.34, 0.06), (0, 0.34)], 0.04, (0, 0, 5)).plus(lambda p: 0.035 * np.sin(np.arctan2(p[:, 0] - 0.1, p[:, 2] - 0.05) * 38)), F(lambda p: p[:, 1] - 2.75)), PP, None, 0.0440, 1500, **big, tone=lambda p: 0.70 + 0.20 * np.sin(np.arctan2(p[:, 0] - 0.1, p[:, 2] - 0.05) * 38))
    door = b(0, 0.78, -1.34, 0.92, 1.36, 0.60, 0.0) | cyl((0, 1.46, -1.34), 0.46, 0.30, 0.0, "z")
    m.add(both(door, both(st.grow(0.05), F(lambda p: p[:, 2]))), GZ, None, 0.0300, 900, tone=lambda p: 0.90 + 0.14 * (np.sin(p[:, 0] * 30) > -0.7))
    m.add(both(cut(door.grow(0.10), door), both(st.grow(0.11), F(lambda p: p[:, 2]))), DW, None, 0.0320, 900)
    m.add(ell((0.28, 0.95, -1.325), 0.055), BR, None, 0.0200, 120)
    for a, y in ((0.95, 1.55), (-1.05, 1.75), (2.6, 1.7)):
        dx, dz = math.sin(a), -math.cos(a)
        R0 = 1.06
        m.add(tor((dx * R0, y, dz * R0), 0.27, 0.055, "z", (0, math.degrees(math.atan2(-dx, -dz)), 0)), DW, None, 0.0260, 460)
        m.add(cyl((dx * (R0 - 0.02), y, dz * (R0 - 0.02)), 0.25, 0.035, 0.0, "z", (0, math.degrees(math.atan2(-dx, -dz)), 0)), GL, None, 0.0260, 200)
    m.add(U(cyl((1.25, 3.95, 0.6), 0.17, 0.62, 0.02, "y", (0, 0, -7)), tor((1.32, 4.55, 0.6), 0.18, 0.05), k=0.02), ST, None, 0.0330, 460, **big)
    bits(m, [b(0.0, -0.02 + 0.0, -1.62 - 0.36 * k, 1.05 - 0.12 * k, 0.16, 0.34, 0.05) for k in range(2)], ST, 0.0280, 260)
    m.bake(reach=0.8, ground=0.0).save()


def hat_party():
    """Paper, elastic, and a hopeful colour."""
    m = Model("hat_party", origin=HEAD)
    cy = 1.70
    cone = cyl((0.05, cy + 0.455, 0.03), 0.190, 0.245, 0.006, "y", (0, 0, -9), rad2=0.006)
    m.add(cone, WD, None, 0.0125, 460, tone=lambda p: 0.80 + 0.46 * (np.sin(p[:, 1] * 44 + np.arctan2(p[:, 0], p[:, 2]) * 2) > 0))
    r = np.random.default_rng(2)
    m.add(ell((0.095, cy + 0.715, 0.03), 0.058).plus(lambda p: 0.014 * np.sin(p[:, 0] * 95) * np.sin(p[:, 1] * 88) * np.sin(p[:, 2] * 91)), LN, None, 0.0100, 360)
    m.add(tor((0.012, cy + 0.215, 0.03), 0.192, 0.018, "y", (0, 0, -9)), LN, None, 0.0105, 360)
    m.bake(reach=0.2).save()


ALL = [v for k, v in list(globals().items()) if callable(v) and (k.startswith("rm_") or k in ("shroom_house", "hat_party")) and getattr(v, "__module__", None) == __name__]
if __name__ == "__main__":
    bpy.ops.wm.read_factory_settings(use_empty=True)
    for f in ([globals()[n] for n in sys.argv[sys.argv.index("--only") + 1].split(",")] if "--only" in sys.argv else ALL):
        f()
