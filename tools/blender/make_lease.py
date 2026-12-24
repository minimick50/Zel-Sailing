# What Redsail Isles & Holdings puts on an isle once it's decided it owns it, and what gets used
# to change its mind: the office, the notice, the village bell, the ferry, and things to tie rope to.
#   blender -b --python make_lease.py -- --only ls_office,ls_ferry
# Slots as in make_isles.py. Things stand on y = 0 and face -z.
import os
import sys

sys.path.append(os.path.dirname(os.path.abspath(__file__)))
from make_places import *


def ls_office():
    """A trestle table, a ledger, a cash box and a striped awning, so they can own things in the rain."""
    m = Place("ls_office")
    legs = [post((x, -0.25, z), (x, 2.35 if z > 0 else 2.05, z), 0.050, 0.042, k) for k, (x, z) in enumerate(((-1.45, 0.95), (1.45, 0.95), (-1.45, -0.95), (1.45, -0.95)))]
    bars = [cap((-1.50, 2.33, 0.95), (1.50, 2.33, 0.95), 0.036), cap((-1.50, 2.03, -0.95), (1.50, 2.03, -0.95), 0.036)]
    m.add(U(*legs, *bars), DWOOD, None, 0.022, 900, tone=clumps(legs + bars, 0.1, 1, 1.15))
    # The awning, in stripes, with a scalloped edge down the front.
    n = 8
    for col, keep in ((RED, 0), (WHITE_, 1)):
        parts = []
        for i in range(n):
            if i % 2 != keep:
                continue
            x = -1.62 + 3.24 * (i + 0.5) / n
            w = 3.24 / n / 2 - 0.004
            f = box((x, 2.24, 0), (w, 0.016, 1.24), 0.006, (-9.0, 0, 0)).plus(lambda p: 0.045 * np.cos(p[:, 2] * 1.5) ** 2 - 0.02)
            drop = U(box((x, 1.94, -1.22), (w, 0.10, 0.014), 0.006), cyl((x, 1.85, -1.22), w, 0.014, 0.006, "z"))
            parts += [f, drop]
        m.add(U(*parts), col, None, 0.022, 1000, tone=clumps(parts, 0.04, 2, 1.0))
    # Under it, the desk.
    top = [box((x, 0.83, -0.28), (0.20, 0.028, 0.44), 0.010) for x in np.linspace(-0.84, 0.84, 5)]
    tr = [cap((s * 0.80 + d, -0.02, -0.28 + e * 0.34), (s * 0.80, 0.80, -0.28 + e * 0.10), 0.032) for s in (-1, 1) for d, e in ((-0.14, -1), (0.14, -1), (-0.14, 1), (0.14, 1))]
    m.add(grain(U(*top, *tr), 0.003, 22.0, 0), WOOD, None, 0.020, 1300, tone=clumps(top + tr, 0.12, 2, 1.0))
    cloth = [box((0, 0.868, -0.28), (0.66, 0.008, 0.46), 0.004), box((0, 0.66, -0.735), (0.66, 0.21, 0.008), 0.004).plus(lambda p: 0.012 * np.sin(p[:, 0] * 14))]
    m.add(U(*cloth), RED, None, 0.018, 600, tone=flat(0.92))
    page = U(box((-0.115, 0.905, -0.30), (0.110, 0.018, 0.150), 0.006, (0, 0, 5)), box((0.115, 0.905, -0.30), (0.110, 0.018, 0.150), 0.006, (0, 0, -5)))
    m.add(page, WHITE_, None, 0.012, 260)
    lines = [box((s * 0.115, 0.9265 - 0.0 * abs(s), -0.42 + 0.030 * k), (0.080, 0.0022, 0.004), 0.001, (0, 0, -5 * s)) for s in (-1, 1) for k in range(9)]
    m.add(U(*lines), INK, None, 0.0065, 260)
    m.add(box((0, 0.888, -0.30), (0.245, 0.010, 0.170), 0.004), DWOOD, None, 0.012, 120)
    # Cash box, inkwell, a stamp the size of a fist, and a bell to ring for service that doesn't come.
    m.add(U(box((0.62, 0.955, -0.20), (0.155, 0.085, 0.110), 0.012), cyl((0.62, 1.035, -0.20), 0.110, 0.150, 0.01, "x") & above(1.03)), IRON, None, 0.014, 420, tone=flat(1.3))
    m.add(U(box((0.62, 0.975, -0.315), (0.030, 0.034, 0.010), 0.004), tor((0.62, 1.155, -0.20), 0.045, 0.010, "z"), rev((-0.40, 0.875, -0.50), [(0, 0), (0.062, 0), (0.058, 0.018), (0.040, 0.046), (0.012, 0.055), (0, 0.055)], 0.003), ell((-0.40, 0.940, -0.50), 0.010)), BRASS_, None, 0.009, 420)
    m.add(U(rev((-0.62, 0.875, -0.34), [(0, 0), (0.060, 0), (0.060, 0.05), (0.022, 0.062), (0.022, 0.11), (0.038, 0.135), (0.030, 0.165), (0, 0.17)], 0.004)), DWOOD, None, 0.010, 300)
    m.add(rev((-0.58, 0.875, -0.12), [(0, 0), (0.045, 0), (0.050, 0.03), (0.024, 0.055), (0.024, 0.066), (0, 0.066)], 0.004), INK, None, 0.009, 200, tone=flat(2.0))
    m.add(lock([(-0.58, 0.93, -0.12), (-0.54, 1.03, -0.08), (-0.50, 1.15, -0.06)], [0.004, 0.022, 0.003], 0.25, (0, 0, -1), 12), WHITE_, None, 0.008, 140)
    st = [box((0.08, 0.46, 0.52), (0.19, 0.022, 0.16), 0.01), *[cap((0.08 + s * 0.15, 0.0, 0.52 + z * 0.13), (0.08 + s * 0.12, 0.45, 0.52 + z * 0.10), 0.019) for s in (-1, 1) for z in (-1, 1)]]
    m.add(U(*st), WOOD, None, 0.016, 340, tone=flat(0.9))
    # Everything that's come in this week, still in its boxes.
    bx = [box((-1.02, 0.20, 0.55), (0.24, 0.20, 0.20), 0.014, (0, 9, 0)), box((-0.98, 0.55, 0.56), (0.19, 0.15, 0.17), 0.012, (0, -14, 0))]
    m.add(U(*bx), WOOD, None, 0.022, 300, tone=clumps(bx, 0.1, 4, 1.1))
    m.add(U(*[lock([(-1.0 + dx, 0.76, 0.56 + dz), (-1.0 + dx * 1.2, 0.90, 0.56 + dz * 1.4)], [0.030, 0.030], n=6) for dx, dz in ((-0.08, 0.02), (0.02, -0.05), (0.09, 0.05), (0.0, 0.06))]), WHITE_, None, 0.012, 260)
    done(m, 0.6)


def ls_board():
    """The notice. It says what it says, and then there's a great deal more of it, smaller."""
    m = Place("ls_board")
    w = [post((s * 0.72, -0.25, 0), (s * 0.72, 2.05, 0), 0.060, 0.052, s) for s in (-1, 1)]
    bd = [box((0, y, 0.0), (0.70, 0.125, 0.026), 0.010) for y in np.linspace(0.92, 1.72, 4)]
    hat = [box((s * 0.42, 2.06, -0.02), (0.50, 0.022, 0.17), 0.008, (0, 0, -s * 13)) for s in (-1, 1)]
    m.add(U(*w), DWOOD, None, 0.022, 420, tone=flat(1.15))
    m.add(grain(U(*bd, *hat), 0.003, 20.0, 1), WOOD, None, 0.020, 760, tone=clumps(bd + hat, 0.13, 3, 1.0))
    sh = [box((-0.10, 1.34, -0.040), (0.30, 0.42, 0.006), 0.003, (0, 0, 1.5)), box((0.44, 1.52, -0.040), (0.15, 0.20, 0.006), 0.003, (0, 0, -4)), box((0.44, 1.08, -0.040), (0.16, 0.16, 0.006), 0.003, (0, 0, 5))]
    m.add(U(*sh).plus(lambda p: 0.004 * np.sin(p[:, 0] * 9 + p[:, 1] * 6)), WHITE_, None, 0.014, 460)
    ink = [box((-0.10, 1.66, -0.050), (0.21, 0.026, 0.004), 0.002, (0, 0, 1.5))]
    g = np.random.default_rng(4)
    y = 1.60
    while y > 1.02:
        k = max(0.0040, 0.011 - (1.60 - y) * 0.016)
        l = g.uniform(0.21, 0.25)
        ink.append(box((-0.10 - 0.25 + l, y, -0.049), (l, k, 0.003), 0.001, (0, 0, 1.5)))
        y -= k * 2 + 0.017
    ink += [box((0.44, 1.60 - 0.045 * k, -0.049), (0.10, 0.008, 0.003), 0.001, (0, 0, -4)) for k in range(5)]
    ink += [box((0.44, 1.16 - 0.042 * k, -0.049), (0.11, 0.008, 0.003), 0.001, (0, 0, 5)) for k in range(4)]
    m.add(U(*ink), INK, None, 0.0075, 900)
    m.add(U(cyl((0.08, 1.00, -0.052), 0.055, 0.010, 0.005, "z").plus(lambda p: 0.005 * np.sin(np.arctan2(p[:, 1] - 1.0, p[:, 0] - 0.08) * 7)), box((0.045, 0.90, -0.050), (0.016, 0.075, 0.004), 0.002, (0, 0, -9)), box((0.115, 0.90, -0.050), (0.016, 0.075, 0.004), 0.002, (0, 0, 9))), RED, None, 0.009, 340)
    m.add(U(*[ell((x, y, -0.055), 0.013) for x, y in ((-0.36, 1.73), (0.17, 1.74), (0.34, 1.68), (0.55, 1.69), (0.33, 1.21), (0.56, 1.20))]), BRASS_, None, 0.008, 240)
    done(m, 0.5)


def ls_bell():
    """The village bell. It's for fires, weddings, and this."""
    m = Place("ls_bell")
    w = [cap((s * 0.78, -0.25, z), (s * 0.60, 2.45, 0), 0.070, 0.055) for s in (-1, 1) for z in (-0.52, 0.52)] + [cap((-0.86, 2.42, 0), (0.86, 2.42, 0), 0.080)] + [cap((s * 0.74, 0.50, -0.40), (s * 0.74, 0.50, 0.40), 0.042) for s in (-1, 1)]
    m.add(U(*w), DWOOD, None, 0.028, 1300, tone=clumps(w, 0.1, 1, 1.12))
    rf = [box((0, 2.72, s * 0.25), (1.02, 0.026, 0.33), 0.010, (s * 32, 0, 0)) for s in (-1, 1)]
    m.add(U(*rf, cap((-1.04, 2.90, 0), (1.04, 2.90, 0), 0.038)).plus(lambda p: -0.008 * np.maximum(np.sin(p[:, 0] * 21), 0)), WOOD, None, 0.024, 760, tone=clumps(rf, 0.06, 4, 0.95))
    b = rev((0, 1.55, 0), [(0.0, 0.70), (0.09, 0.70), (0.17, 0.64), (0.205, 0.50), (0.225, 0.28), (0.285, 0.10), (0.350, 0.0), (0.325, -0.02), (0.250, 0.08), (0.180, 0.26), (0.150, 0.50), (0, 0.58)], 0.010)
    m.add(U(b, *[tor((0, 1.55 + y, 0), r, 0.012) for y, r in ((0.10, 0.288), (0.50, 0.208))], tor((0, 2.30, 0), 0.060, 0.020, "z")), BRASS_, None, 0.017, 1500, tone=tone(0.82, 1.08, 1.5, 2.2))
    m.add(U(cap((0, 2.05, 0), (0, 1.55, 0), 0.016), ell((0, 1.50, 0), 0.060)), IRON, None, 0.014, 260)
    m.add(U(rope((0, 1.45, 0), (0.05, 0.62, -0.05), 0.0, 0.017), tor((0.05, 0.60, -0.05), 0.030, 0.018, "x"), lock([(0.05, 0.58, -0.05), (0.05, 0.42, -0.05)], [0.030, 0.052], n=8)), STRAW, None, 0.013, 420)
    st = [rock_((s * 0.80 + dx, 0.02, z), (0.20, 0.13, 0.20), k + 40, 0.05) for k, (s, dx, z) in enumerate(((-1, 0, 0.5), (-1, 0.02, -0.5), (1, 0, 0.5), (1, -0.02, -0.5)))]
    m.add(U(*st), STONE, None, 0.032, 420, tone=clumps(st, 0.1, 2, 1.0))
    done(m, 0.6)


def ls_mount():
    """What a wall gun sits on: a slide, a pivot, and a ring somebody will regret."""
    m = Place("ls_mount")
    m.add(rough(U(cyl((0, 0.08, 0), 0.92, 0.10, 0.03), cyl((0, 0.24, 0), 0.70, 0.08, 0.03)), 0.006, 8.0), STONE, None, 0.035, 700, tone=flat(1.0), crease=34)
    w = [box((s * 0.30, 0.42, 0.05), (0.085, 0.10, 0.92), 0.02) for s in (-1, 1)] + [box((0, 0.42, z), (0.30, 0.07, 0.085), 0.02) for z in (-0.72, 0.05, 0.82)]
    m.add(grain(U(*w), 0.004, 12.0, 2), DWOOD, None, 0.024, 700, tone=clumps(w, 0.1, 2, 1.15))
    m.add(U(tor((0, 0.42, 1.06), 0.115, 0.030, "x"), cap((0, 0.42, 0.88), (0, 0.42, 0.97), 0.036), *[cyl((s * 0.30, 0.34, 0.80), 0.070, 0.10, 0.01, "x") for s in (-1, 1)], cyl((0, 0.33, 0), 0.12, 0.05, 0.01), *[ell((s * 0.30, 0.53, z), 0.026) for s in (-1, 1) for z in (-0.72, 0.05, 0.82)]), IRON, None, 0.016, 700)
    done(m, 0.5)


def ls_gate():
    """A barred door made out of other doors. It opens outward if you ask a boat."""
    m = Place("ls_gate")
    p_ = planks(-1.45, 1.45, 8, 0, 0, 2.9, 0.09, 14)
    bd = [box((-1.27 + 0.363 * i, 1.45 + 0.05 * math.sin(i * 2.4), 0.0), (0.172, 1.45 + 0.05 * math.sin(i * 2.4), 0.05), 0.014) for i in range(8)]
    m.add(grain(U(*bd), 0.005, 9.0, 1), WOOD, None, 0.028, 1600, tone=clumps(bd, 0.16, 3, 0.95))
    br = [box((0, y, -0.085), (1.46, 0.105, 0.040), 0.012) for y in (0.55, 2.35)] + [box((0, 1.45, -0.085), (1.62, 0.085, 0.036), 0.012, (0, 0, 32))]
    m.add(grain(U(*br), 0.004, 10.0, 0), DWOOD, None, 0.024, 760, tone=clumps(br, 0.08, 5, 1.2))
    m.add(U(tor((0, 1.45, -0.20), 0.150, 0.032, "z"), cap((0, 1.60, -0.10), (0, 1.60, -0.20), 0.040), *[ell((x, y, -0.125), 0.030) for x in (-1.25, -0.6, 0.6, 1.25) for y in (0.55, 2.35)], *[box((s * 1.40, y, -0.060), (0.075, 0.16, 0.075), 0.012) for s in (-1, 1) for y in (0.55, 2.35)]), IRON, None, 0.018, 1000)
    done(m, 0.5)


def ls_ferry():
    """The Ferret. She's broad, she's flat, and she's never once been early."""
    m = Place("ls_ferry")
    big = dict(lo=(-2.5, -1.6, -5.6), hi=(2.5, 4.6, 5.6))
    hull_ = loft([(-1.0, 1.10, 3.7), (-0.55, 1.75, 4.5), (0.0, 1.98, 4.85), (0.62, 2.05, 5.05), (2.6, 2.10, 5.20)], 0.03, 2.7)
    pinch = lambda p: np.stack((p[:, 0] / np.maximum(1 - (np.abs(p[:, 2]) / 5.35) ** 4.0, 0.06) ** 0.55, p[:, 1] - 0.34 * (np.abs(p[:, 2]) / 5.0) ** 3, p[:, 2]), 1)
    shell = F(lambda p: hull_(pinch(p)) * 0.55)
    skin_ = both(shell.shell(0.13), below(0.58)).plus(lambda p: -0.014 * np.maximum(np.sin(p[:, 1] * 24), 0))
    m.add(both(skin_, below(0.16)), DWOOD, None, 0.070, 2400, tone=flat(1.05), **big)
    m.add(both(skin_, above(0.14)), PAINT, None, 0.070, 1900, tone=flat(1.0), **big)
    m.add(both(shell.grow(0.05).shell(0.20), band(0.52, 0.62)), STRAW, None, 0.060, 1500, tone=flat(0.98), **big)
    dk = both(U(*[box((-1.80 + 0.30 * i, -0.02, 0), (0.142, 0.05, 5.0), 0.012) for i in range(13)]), shell.grow(-0.05))
    m.add(dk, WOOD, None, 0.050, 1500, tone=clumps([box((-1.80 + 0.30 * i, -0.02, 0), (0.142, 0.05, 5.0), 0.012) for i in range(13)], 0.13, 6, 1.05), **big)
    be = [box((s * 1.30, 0.42, 0.45), (0.23, 0.030, 1.75), 0.012) for s in (-1, 1)] + [box((s * 1.54, 0.74, 0.45), (0.028, 0.13, 1.75), 0.012, (0, 0, -s * 8)) for s in (-1, 1)] + [box((s * 1.30, 0.20, z), (0.19, 0.20, 0.035), 0.01) for s in (-1, 1) for z in (-1.1, 0.45, 2.0)]
    m.add(U(*be), WOOD, None, 0.034, 900, tone=clumps(be, 0.08, 2, 0.88), **big)
    po = [post((s * 1.66, 0.0, z), (s * 1.62, 2.50, z), 0.050, 0.044, k) for k, (s, z) in enumerate(((-1, -1.45), (1, -1.45), (-1, 2.35), (1, 2.35)))]
    m.add(U(*po, *[cap((s * 1.62, 2.48, -1.45), (s * 1.62, 2.48, 2.35), 0.034) for s in (-1, 1)]), DWOOD, None, 0.032, 700, tone=flat(1.25), **big)
    n = 10
    for col, keep in ((WHITE_, 0), (PAINT, 1)):
        pr = []
        for i in range(n):
            if i % 2 == keep:
                z = -1.75 + 4.40 * (i + 0.5) / n
                arch = F(lambda p, z=z: np.maximum(np.abs(np.hypot(p[:, 0] / 1.9, (p[:, 1] - 1.60) / 1.32) - 1.0) * 1.2 - 0.016, np.maximum(np.abs(p[:, 2] - z) - 0.217, 2.44 - p[:, 1])))
                pr += [arch, *[box((s * 1.77, 2.36, z), (0.012, 0.11, 0.21), 0.005) for s in (-1, 1)]]
        m.add(U(*pr), col, None, 0.040, 1300, tone=flat(1.0), **big)
    # The wheel, a bell, and a bucket she's had since she was launched.
    wh = [tor((0, 0.98, 3.05), 0.36, 0.028, "z"), *[cap((0, 0.98, 3.05), (math.cos(a) * 0.50, 0.98 + math.sin(a) * 0.50, 3.05), 0.020) for a in np.linspace(0, math.tau, 9)[:-1]], cyl((0, 0.98, 3.05), 0.075, 0.05, 0.01, "z"), box((0, 0.45, 3.18), (0.12, 0.50, 0.09), 0.02)]
    m.add(U(*wh), DWOOD, None, 0.024, 1100, tone=flat(1.35), **big)
    m.add(U(rev((1.10, 1.55, -2.35), [(0, 0.26), (0.05, 0.26), (0.09, 0.20), (0.11, 0.08), (0.16, 0.0), (0.13, 0.0), (0.08, 0.10), (0, 0.18)], 0.006), tor((0, 0.98, 3.05), 0.36, 0.034, "z") & F(lambda p: np.abs(np.sin(np.arctan2(p[:, 1] - 0.98, p[:, 0]) * 4)) - 0.25)), BRASS_, None, 0.020, 600, **big)
    m.add(U(post((1.10, 0.0, -2.35), (1.10, 1.95, -2.35), 0.045, 0.040), cap((0.92, 1.88, -2.35), (1.28, 1.88, -2.35), 0.030)), DWOOD, None, 0.026, 300, tone=flat(1.25), **big)
    ty = [tor((s * (2.00 if abs(z) < 3 else 1.72), 0.18, z), 0.24, 0.085, "x") for s in (-1, 1) for z in (-3.4, -1.2, 1.0, 3.2)]
    m.add(U(*ty), STRAW, None, 0.036, 1300, tone=flat(0.72), **big)
    m.add(rev((-0.95, 0.03, 3.3), [(0, 0), (0.15, 0), (0.20, 0.30), (0.17, 0.30), (0.13, 0.04), (0, 0.04)], 0.008), IRON, None, 0.022, 300, tone=flat(1.4), **big)
    m.bake(rays=36, reach=0.8).save()


def ls_stop():
    """Where you wait. There's a timetable. It's under glass, like the rest of the fiction."""
    m = Place("ls_stop")
    m.add(U(post((0, -0.3, 0), (0, 2.75, 0), 0.075, 0.062)), DWOOD, None, 0.024, 360, tone=flat(1.15))
    rd = cyl((0, 2.62, -0.09), 0.34, 0.026, 0.010, "z")
    m.add(rd, WHITE_, None, 0.018, 420)
    m.add(U(tor((0, 2.62, -0.09), 0.34, 0.036, "z")), PAINT, None, 0.018, 420)
    # A ferret, or possibly a boat.
    fe = U(lock([(-0.20, 2.60, -0.125), (-0.08, 2.66, -0.125), (0.06, 2.60, -0.125), (0.16, 2.67, -0.125)], [0.022, 0.044, 0.046, 0.036], 0.5, (0, 0, -1), 14), ell((0.205, 2.70, -0.125), (0.050, 0.036, 0.016)), lock([(-0.20, 2.60, -0.125), (-0.27, 2.68, -0.125)], [0.024, 0.008], 0.5, (0, 0, -1), 8), *[cap((x, 2.60, -0.125), (x - 0.01, 2.535, -0.125), 0.013) for x in (-0.12, 0.10)], *[box((0, 2.49 - 0.0, -0.125), (0.20, 0.010, 0.008), 0.004)], k=0.008)
    m.add(fe, INK, None, 0.012, 460)
    tb = box((0, 1.58, -0.09), (0.27, 0.34, 0.030), 0.012)
    m.add(tb, WOOD, None, 0.020, 200)
    m.add(box((0, 1.58, -0.122), (0.22, 0.29, 0.006), 0.003), WHITE_, None, 0.014, 160)
    m.add(U(*[box((-0.08, 1.80 - 0.052 * k, -0.131), (0.10, 0.009, 0.003), 0.001) for k in range(9)], *[box((0.13, 1.80 - 0.052 * k, -0.131), (0.045, 0.009, 0.003), 0.001) for k in range(9)]), INK, None, 0.0075, 560)
    be = [box((0, 0.44, 0.42 - 0.0), (0.95, 0.030, 0.17), 0.012), box((0, 0.80, 0.60), (0.95, 0.10, 0.024), 0.012, (8, 0, 0))] + [box((s * 0.72, 0.21, 0.42), (0.045, 0.22, 0.14), 0.012) for s in (-1, 1)] + [cap((s * 0.72, 0.40, 0.55), (s * 0.72, 0.88, 0.63), 0.026) for s in (-1, 1)]
    m.add(grain(U(*be), 0.003, 18.0, 0), WOOD, None, 0.022, 760, tone=clumps(be, 0.1, 2, 1.05))
    m.add(U(rev((0.30, 2.05, -0.02), [(0, 0.20), (0.04, 0.20), (0.07, 0.15), (0.085, 0.06), (0.125, 0.0), (0.10, 0.0), (0.06, 0.08), (0, 0.13)], 0.005)), BRASS_, None, 0.012, 420)
    m.add(U(cap((0, 2.32, -0.02), (0.34, 2.32, -0.02), 0.022), cap((0.30, 2.30, -0.02), (0.30, 2.22, -0.02), 0.010)), IRON, None, 0.012, 180)
    m.add(rope((0.30, 2.06, -0.02), (0.30, 1.72, -0.02), 0.0, 0.010), STRAW, None, 0.009, 140)
    done(m, 0.5)


def ls_pulley():
    """A wheel, a hook and a crossbar. The crossbar's you."""
    m = Model("ls_pulley")
    m.add(U(cyl((0, 0, 0), 0.105, 0.030, 0.006, "x"), tor((0, 0, 0), 0.105, 0.018, "x")), BRASS_, None, 0.009, 420)
    m.add(U(box((0.052, -0.07, 0), (0.009, 0.17, 0.030), 0.006), box((-0.052, -0.07, 0), (0.009, 0.17, 0.030), 0.006), cap((-0.062, 0, 0), (0.062, 0, 0), 0.018), cap((-0.06, -0.24, 0), (0.06, -0.24, 0), 0.020), cap((0, -0.24, 0), (0, -0.36, 0), 0.014)), IRON, None, 0.008, 480)
    m.add(cap((-0.28, -0.39, 0), (0.28, -0.39, 0), 0.026), WOOD, None, 0.010, 200)
    m.add(U(*[cap((s * 0.16, -0.39, 0), (s * 0.26, -0.39, 0), 0.032) for s in (-1, 1)]), STRAW, None, 0.010, 200, tone=flat(0.9))
    m.bake(reach=0.1).save()


def ls_safe():
    """The rent. It's got a lock on it that cost more than what's inside."""
    m = Place("ls_safe")
    m.add(U(box((0, 0.72, 0), (0.56, 0.66, 0.48), 0.05), *[ell((s * 0.42, 0.06, z), (0.10, 0.075, 0.10)) for s in (-1, 1) for z in (-0.34, 0.34)]), IRON, None, 0.026, 900, tone=tone(0.95, 1.5, 0.0, 1.4), crease=34)
    m.add(both(box((0, 0.72, -0.49), (0.44, 0.54, 0.030), 0.02), F(lambda p: -box((0, 0.72, -0.53), (0.37, 0.47, 0.016), 0.01)(p))), IRON, None, 0.018, 700, tone=flat(1.7), crease=34)
    m.add(U(tor((0.10, 0.74, -0.565), 0.125, 0.016, "z"), *[cap((0.10, 0.74, -0.565), (0.10 + math.cos(a) * 0.125, 0.74 + math.sin(a) * 0.125, -0.565), 0.011) for a in np.linspace(0.4, 0.4 + math.tau, 6)[:-1]], cyl((0.10, 0.74, -0.54), 0.035, 0.03, 0.006, "z"), cyl((-0.20, 0.80, -0.525), 0.062, 0.014, 0.005, "z"), *[cyl((0.46, y, -0.50), 0.034, 0.085, 0.01) for y in (0.42, 1.04)], box((0, 1.12, -0.525), (0.15, 0.035, 0.008), 0.004)), BRASS_, None, 0.012, 1200)
    done(m, 0.5)


def ls_shelf():
    """Every isle's papers, in the order they were annoying."""
    m = Place("ls_shelf")
    fr = [box((s * 1.12, 1.15, 0), (0.045, 1.15, 0.24), 0.01) for s in (-1, 0, 1)] + [box((0, y, 0), (1.12, 0.026, 0.24), 0.008) for y in (0.10, 0.62, 1.14, 1.66, 2.26)] + [box((0, 1.15, 0.225), (1.10, 1.12, 0.012), 0.004)]
    m.add(grain(U(*fr), 0.003, 14.0, 1), DWOOD, None, 0.028, 1300, tone=clumps(fr, 0.08, 3, 1.2))
    g = np.random.default_rng(12)
    piles = {WHITE_: [], RED: [], STRAW: [], PAINT: []}
    for y in (0.13, 0.65, 1.17, 1.69):
        for a, b in ((-1.05, -0.07), (0.07, 1.05)):
            x = a
            while x < b - 0.06:
                w = g.uniform(0.05, 0.12)
                if x + w > b:
                    break
                h = g.uniform(0.24, 0.42)
                kind = [WHITE_, RED, STRAW, PAINT, STRAW][int(g.integers(0, 5))]
                if g.random() < 0.24:
                    piles[WHITE_].append(U(*[cap((x + 0.05, y + 0.05 + 0.075 * k, -0.16), (x + 0.05, y + 0.05 + 0.075 * k, 0.12), 0.036) for k in range(int(g.integers(2, 5)))]))
                    x += 0.13
                    continue
                piles[kind].append(box((x + w / 2, y + h / 2, 0.01), (w / 2 - 0.004, h / 2, 0.17), 0.006, (0, 0, g.uniform(-3, 3))))
                x += w + 0.003
    for k, fs in piles.items():
        m.add(U(*fs), k, None, 0.024, 900, tone=clumps(fs, 0.12, k, 0.92))
    done(m, 0.4)


def ls_shackle():
    """An eye bolt in a block: what a rope's looking for."""
    m = Place("ls_shackle")
    m.add(rough(box((0, 0.10, 0), (0.24, 0.13, 0.24), 0.03), 0.006, 9.0), STONE, None, 0.022, 260, crease=34)
    m.add(U(tor((0, 0.40, 0), 0.13, 0.032, "z"), cyl((0, 0.25, 0), 0.075, 0.03, 0.01)), IRON, None, 0.014, 420)
    done(m, 0.3)


ALL = [ls_office, ls_board, ls_bell, ls_mount, ls_gate, ls_ferry, ls_stop, ls_pulley, ls_safe, ls_shelf, ls_shackle]

if __name__ == "__main__":
    bpy.ops.wm.read_factory_settings(use_empty=True)
    if "--only" in sys.argv:
        for name in sys.argv[sys.argv.index("--only") + 1].split(","):
            globals()[name]()
    else:
        for f in ALL:
            f()
    print("LEASE DONE")
