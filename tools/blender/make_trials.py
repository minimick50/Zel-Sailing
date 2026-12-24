# Everything the Seaward Trials are held with, on and by: the stones on the isles, the ground that
# comes up out of the sea, what you aim at once you're on it, and the party who does the judging.
#   blender -b --python make_trials.py -- --only sw_stone,adjudicator
# Slots as in make_isles.py. Things stand on y = 0 and face -z.
import os
import sys

sys.path.append(os.path.dirname(os.path.abspath(__file__)))
from make_places import *
from make_arms import wrap


def flatten(g, z):
    """A mark drawn on the plane at z, good all the way through."""
    return F(lambda p: g(np.stack((p[:, 0], p[:, 1], np.full(len(p), z)), 1)))


def curl(cx, cy, r, turns=2.1, w=0.020, start=0.0, hand=1, inner=0.12):
    """The Windsmiths' mark: a line that can't leave itself alone. Drawn facing -z."""
    q = np.linspace(0, 1, int(22 * turns))
    pts = [(cx + hand * math.cos(start + t * turns * math.tau) * r * (inner + (1 - inner) * t), cy + math.sin(start + t * turns * math.tau) * r * (inner + (1 - inner) * t), 0.0) for t in q]
    return U(*[cap(a, b, w) for a, b in zip(pts, pts[1:])])


def carve(f, marks, z, deep=0.024, side=None):
    """f with marks cut into it, and what's left in the bottom of the cut."""
    g = both(flatten(marks, 0.0), side if side is not None else front(z))
    return cut(f, both(g, f.grow(0.05) - f.grow(-deep))), both(both(g.grow(0.004), f.grow(-deep + 0.006)), F(lambda p: -f(p) - deep - 0.016))


# ------------------------------------------------------------------ on the isles
def sw_stone():
    """One of the sixteen. There's a hole through it for the medal, and a step for the entrant."""
    m = Place("sw_stone")
    f = loft([(-0.25, 0.62, 0.30, 0, 3.4), (0.4, 0.60, 0.29, 0, 3.2), (1.3, 0.56, 0.26, 0, 3.2), (2.2, 0.60, 0.25, 0, 3.0), (2.75, 0.52, 0.22, 0, 2.8), (3.05, 0.30, 0.15, 0, 2.4)], 0.06, 3.2)
    f = cut(f, cyl((0, 2.34, 0), 0.30, 0.6, 0.02, "z"), k=0.05)
    f = U(f, both(tor((0, 2.34, -0.24), 0.36, 0.055, "z") | tor((0, 2.34, 0.24), 0.36, 0.055, "z"), f.grow(0.07)), k=0.03)
    f = rough(f, 0.016, 6.0, 4.0)
    marks = U(curl(0, 1.32, 0.30, 2.6, 0.021), *[curl(s * 0.31, 0.70, 0.115, 1.6, 0.016, 0.6, s) for s in (-1, 1)], cap((-0.40, 0.46, 0), (0.40, 0.46, 0), 0.013), cap((-0.40, 0.99, 0), (-0.27, 0.99, 0), 0.013), cap((0.27, 0.99, 0), (0.40, 0.99, 0), 0.013), cap((-0.12, 0.70, 0), (0.12, 0.70, 0), 0.013))
    f, glow = carve(f, marks, 0.0, 0.026)
    m.add(f, STONE, None, 0.026, 4200, tone=tone(0.80, 1.10, 0.0, 2.9), crease=34)
    m.add(glow, GLOW, None, 0.016, 1500)
    st = [rock_((0, 0.02, -0.10), (0.98, 0.15, 0.80), 11, 0.06), rock_((-0.03, 0.17, 0.02), (0.78, 0.10, 0.54), 12, 0.05)]
    m.add(U(*st), DSTONE, None, 0.040, 700, tone=clumps(st, 0.08, 2, 1.25), crease=34)
    m.add(both(moss_on(f, 3.02, 0.035, 0.24, 1.0), above(2.62)), MOSS, None, 0.032, 620)
    m.add(both(moss_on(U(f, *st), 0.14, 0.05, 0.12, 5.0), below(0.60)), MOSS, None, 0.040, 760)
    done(m, 0.8)


def sw_medal():
    """Round, on a ribbon, and smaller than you were hoping."""
    m = Model("sw_medal")
    d = cyl((0, 0, 0), 0.165, 0.020, 0.008, "z")
    f, g = carve(d, curl(0, 0, 0.115, 1.9, 0.010), 0.0, 0.008)
    m.add(U(f, tor((0, 0, 0), 0.168, 0.020, "z")), BRASS_, None, 0.0095, 900)
    m.add(tor((0, 0.205, 0), 0.030, 0.009, "z"), BRASS_, None, 0.008, 160)
    m.ribbon([(0.0, 0.215, 0.0), (-0.035, 0.33, 0.004), (-0.075, 0.46, 0)], [0.036, 0.040, 0.040], (0, 0, -1), RED, thick=0.012, n=8)
    m.ribbon([(0.0, 0.215, -0.008), (0.035, 0.33, -0.004), (0.075, 0.46, 0)], [0.036, 0.040, 0.040], (0, 0, -1), PAINT, thick=0.012, n=8)
    m.bake(reach=0.1).save()


# ------------------------------------------------------------------ the ground
def sw_wedge():
    """An eighth of the Trial Ground, from the judge's face out to the edge. Four rows of flags and a kerb."""
    m = Place("sw_wedge")
    g = np.random.default_rng(21)
    A = math.pi / 4
    st = []
    row = [(1.86, 3.10, 2), (3.10, 4.50, 3), (4.50, 6.05, 4), (6.05, 7.60, 5)]
    for a, b, n in row:
        cuts = np.linspace(-A / 2, A / 2, n + 1)
        for k in range(n):
            mid, half = (cuts[k] + cuts[k + 1]) / 2, (cuts[k + 1] - cuts[k]) / 2
            top, tx, tz = g.uniform(-0.012, 0.012), *g.uniform(-0.006, 0.006, 2)

            def f(p, mid=mid, half=half, a=a, b=b, top=top, tx=tx, tz=tz):
                # A flag that's narrower at the inside, like a slice of something.
                r = np.hypot(p[:, 0], p[:, 2])
                off = np.abs((np.arctan2(p[:, 0], -p[:, 2]) - mid + math.pi) % math.tau - math.pi)
                d = np.maximum(np.maximum(a - r, r - b), (off - half) * r) + 0.022
                return np.maximum(d, np.maximum(p[:, 1] - top - tx * p[:, 0] - tz * p[:, 2], -0.30 - p[:, 1]))
            f = F(f)
            st.append(f)
    edge = []
    for k in range(3):
        t = -A / 2 + A * (k + 0.5) / 3
        edge.append(box((math.sin(t) * 8.05, 0.03, -math.cos(t) * 8.05), (8.05 * math.tan(A / 6) - 0.03, 0.20, 0.43), 0.05, (0, -math.degrees(t), 0)))
    f = rough(U(*st), 0.008, 5.0, 2.0)
    lo, hi = (-3.6, -0.5, -8.7), (3.6, 0.5, -1.5)
    m.add(f, STONE, None, 0.055, 3000, lo=lo, hi=hi, tone=clumps(st, 0.10, 5, 0.98), crease=30)
    m.add(rough(U(*edge), 0.012, 5.0, 1.0), DSTONE, None, 0.055, 700, lo=lo, hi=hi, tone=clumps(edge, 0.08, 3, 1.25), crease=34)
    # What it's stood on, going down where you can't see.
    low = []
    y = -0.30
    for i in range(3):
        R = 7.9 - 0.28 * i
        for k in range(3):
            t = -A / 2 + A * (k + 0.5) / 3
            low.append(box((math.sin(t) * (R - 0.4), y - 0.33, -math.cos(t) * (R - 0.4)), (R * math.tan(A / 6) - 0.015, 0.32, 0.45), 0.07, (g.uniform(-1.5, 1.5), -math.degrees(t), 0)))
        y -= 0.66
    m.add(rough(U(*low), 0.02, 4.0, 3.0), DSTONE, None, 0.085, 760, lo=(-3.7, -2.5, -8.7), hi=(3.7, -0.1, -6.0), tone=clumps(low, 0.12, 4, 0.9), crease=34)
    weed = []
    for k in range(9):
        t, l = g.uniform(-A / 2 + 0.03, A / 2 - 0.03), g.uniform(0.5, 1.5)
        d = np.array((math.sin(t), 0, -math.cos(t)))
        s = np.array((math.cos(t), 0, math.sin(t))) * g.uniform(-0.2, 0.2)
        weed.append(lock([tuple(d * 8.30 + (0, 0.20, 0)), tuple(d * 8.52 + (0, 0.02, 0)), tuple(d * 8.46 + s + (0, -l * 0.6, 0)), tuple(d * 8.36 + s * 2 + (0, -l, 0))], [0.05, 0.10, 0.08, 0.02], 0.35, tuple(d), 10))
    m.add(U(*weed), LEAF, None, 0.045, 620, lo=(-3.7, -1.8, -8.9), hi=(3.7, 0.4, -7.0), tone=clumps(weed, 0.2, 2, 1.0))
    sh = [ell((math.sin(t) * r, 0.02 if r < 7.5 else 0.24, -math.cos(t) * r), (q, q * 0.6, q)) for t, r, q in zip(g.uniform(-A / 2, A / 2, 9), g.uniform(5.8, 8.3, 9), g.uniform(0.05, 0.09, 9))]
    m.add(U(*sh), SHELL, None, 0.034, 260, lo=lo, hi=hi)
    m.bake(rays=40, reach=0.9).save()


def sw_boss():
    """The middle of the ground: somebody's face, looking straight up. It's seen better entrants."""
    m = Place("sw_boss")
    d = cyl((0, -0.12, 0), 1.80, 0.12, 0.03)
    m.add(rough(cut(d, cyl((0, 0.06, 0), 1.42, 0.10, 0.02), k=0.03), 0.008, 5.0), DSTONE, None, 0.045, 900, tone=flat(1.25), crease=34)
    # Laid on its back, so up the face is -z and out of it is +y.
    q = lambda f: F(lambda p: f(np.stack((p[:, 0], -p[:, 2], -p[:, 1]), 1)))
    face = U(ell((0, 0.05, 0.05), (0.72, 0.92, 0.17)), ell((0, -0.55, 0.03), (0.44, 0.36, 0.15)), k=0.10)
    brow = lock([(-0.56, 0.26, -0.02), (-0.30, 0.34, -0.11), (0, 0.24, -0.13), (0.30, 0.34, -0.11), (0.56, 0.26, -0.02)], [0.05, 0.085, 0.06, 0.085, 0.05], n=24)
    nose = U(cap((0, 0.22, -0.11), (0, -0.16, -0.19), 0.055, 0.085), ell((0.075, -0.19, -0.13), (0.06, 0.05, 0.06)).sym(), k=0.04)
    lids = U(ell((0.27, 0.11, -0.085), (0.155, 0.075, 0.055)).sym(), k=0.02)
    lips = U(lock([(-0.20, -0.47, -0.09), (0, -0.43, -0.14), (0.20, -0.47, -0.09)], [0.02, 0.040, 0.02], n=12), lock([(-0.15, -0.53, -0.09), (0, -0.54, -0.135), (0.15, -0.53, -0.09)], [0.02, 0.045, 0.02], n=12), k=0.012)
    f = U(face, brow, nose, lids, lips, k=0.045)
    f = cut(f, U(lock([(0.13, 0.085, -0.14), (0.27, 0.060, -0.15), (0.41, 0.090, -0.12)], [0.012, 0.016, 0.012], n=10)).sym(), k=0.01)
    curls = [cyl((s * (0.80 + 0.06 * math.sin(k)), 0.55 - 0.32 * k, 0.03), 0.155, 0.11, 0.03, "z") for s in (-1, 1) for k in range(5)]
    curls += [cyl((x, 0.96 + 0.10 * math.cos(x * 2.0), 0.03), 0.150, 0.11, 0.03, "z") for x in (-0.50, -0.17, 0.17, 0.50)]
    cu = U(*curls)
    marks = U(*[curl(s * (0.80 + 0.06 * math.sin(k)), 0.55 - 0.32 * k, 0.115, 1.5, 0.014, 0.0, s) for s in (-1, 1) for k in range(5)], *[curl(x, 0.96 + 0.10 * math.cos(x * 2.0), 0.110, 1.5, 0.014, 0.0, 1 if x > 0 else -1) for x in (-0.50, -0.17, 0.17, 0.50)])
    cu, gl = carve(cu, marks, 0.0, 0.018)
    m.add(q(rough(f, 0.008, 8.0)), STONE, None, 0.028, 2600, tone=flat(1.04))
    m.add(q(cu), STONE, None, 0.026, 2400, tone=flat(1.12), crease=34)
    m.add(q(gl), GLOW, None, 0.016, 1300)
    m.bake(rays=40, reach=0.4).save()


def sw_post():
    """Round the edge, one to an eighth. There's a bowl on top for the light."""
    m = Place("sw_post")
    st = [rock_((0, 0.12, 0), (0.34, 0.20, 0.34), 31, 0.05), rock_((0, 0.62, 0), (0.22, 0.34, 0.22), 32, 0.05, (0, 8, 0)), rock_((0.01, 1.22, 0), (0.20, 0.28, 0.20), 33, 0.05, (0, -6, 0)), rock_((0, 1.60, 0), (0.29, 0.10, 0.29), 34, 0.04)]
    f = rough(U(*st), 0.008, 9.0)
    f, gl = carve(f, U(curl(0, 0.70, 0.12, 1.7, 0.014), curl(0, 1.24, 0.09, 1.5, 0.012, 0, -1)), 0.0, 0.020)
    m.add(f, STONE, None, 0.024, 1500, tone=clumps(st, 0.10, 6, 1.02), crease=34)
    m.add(gl, GLOW, None, 0.013, 420)
    m.add(rev((0, 1.70, 0), [(0.0, 0.0), (0.14, 0.0), (0.27, 0.14), (0.29, 0.20), (0.25, 0.20), (0.12, 0.07), (0, 0.07)], 0.012), IRON, None, 0.018, 420)
    m.add(both(moss_on(f, 0.34, 0.03, 0.12, 2.0), below(0.7)), MOSS, None, 0.030, 260)
    done(m, 0.5)


def sw_plate():
    """A flag that gets hot. It gives you a moment's notice, which is more than most things do."""
    m = Place("sw_plate")
    b = box((0, 0.0, 0), (0.80, 0.09, 0.80), 0.035)
    q = lambda f: F(lambda p: f(np.stack((p[:, 0], p[:, 2], -p[:, 1]), 1)))
    marks = U(curl(0, 0, 0.42, 2.4, 0.034), *[cap((s * 0.62, t * 0.36, 0), (s * 0.62, t * 0.62, 0), 0.022) | cap((s * 0.36, t * 0.62, 0), (s * 0.62, t * 0.62, 0), 0.022) for s in (-1, 1) for t in (-1, 1)])
    r = F(lambda p: b(np.stack((p[:, 0], p[:, 2], p[:, 1]), 1)))
    f, gl = carve(r, marks, 0.0, 0.026)
    m.add(q(f), STONE, None, 0.026, 1300, tone=flat(1.0), crease=34)
    m.add(q(gl), GLOW, None, 0.018, 800)
    m.bake(rays=32, reach=0.3).save()


# ------------------------------------------------------------------ what you're up against
def sw_bird():
    """A gull, as remembered by somebody with a saw. Three rings on its chest, for aiming at."""
    m = Model("sw_bird")
    side = outline([(-0.62, 0.10), (-0.42, 0.30), (-0.10, 0.36), (0.10, 0.52), (0.30, 0.58), (0.44, 0.48), (0.64, 0.42), (0.45, 0.36), (0.38, 0.12), (0.16, -0.10), (-0.22, -0.12), (-0.50, -0.02), (-0.78, 0.02)], "z")
    body = F(lambda p: np.maximum(side(p), np.abs(p[:, 2]) - 0.035))
    m.add(both(body, F(lambda p: p[:, 0] - 0.455)), SHELL, None, 0.014, 620, crease=30)
    m.add(both(body, F(lambda p: 0.455 - p[:, 0])), STRAW, None, 0.012, 160, crease=30)
    for z in (-1, 1):
        for r, c in ((0.165, RED), (0.110, SHELL), (0.058, RED)):
            m.add(cyl((0.06, 0.16, z * (0.036 + 0.014 * (0.2 - r) * 5)), r, 0.010, 0.003, "z"), c, None, 0.0105, 130)
        m.add(cyl((0.32, 0.44, z * 0.040), 0.030, 0.008, 0.002, "z"), INK, None, 0.008, 60)
        m.add(both(cyl((-0.24, 0.10, z * 0.044), 0.20, 0.010, 0.003, "z"), F(lambda p: p[:, 1] - 0.10 + 0.25 * (p[:, 0] + 0.24))), IRON, None, 0.012, 140)
    m.add(cap((0.0, -0.08, 0), (0.0, -1.10, 0), 0.028), WOOD, None, 0.014, 160)
    m.bake(reach=0.2).save()


def _board(name, half, high):
    m = Model(name)
    m.add(U(box((0, 0.03, 0.22), (0.34, 0.03, 0.05), 0.01), box((-0.20, 0.32, 0.16), (0.035, 0.36, 0.03), 0.01, (18, 0, 0)), box((0.20, 0.32, 0.16), (0.035, 0.36, 0.03), 0.01, (18, 0, 0))), WOOD, None, 0.018, 260)
    return m


def _sheet(poly, z=0.0, t=0.028):
    f = outline(poly, "z")
    return F(lambda p: np.maximum(f(p), np.abs(p[:, 2] - z) - t))


def sw_raider():
    """A Redsail, flat. It's a fair likeness."""
    m = _board("sw_raider", 0.5, 1.8)
    coat = [(-0.44, 0.10), (-0.40, 0.70), (-0.52, 1.02), (-0.66, 1.36), (-0.52, 1.44), (-0.34, 1.26), (-0.22, 1.34), (0.22, 1.34), (0.36, 1.24), (0.50, 1.50), (0.66, 1.42), (0.50, 1.02), (0.38, 0.72), (0.44, 0.10)]
    m.add(_sheet(coat), RED, None, 0.018, 420, crease=30)
    m.add(_sheet([(-0.17, 1.30), (-0.20, 1.50), (-0.16, 1.70), (0.16, 1.70), (0.20, 1.50), (0.17, 1.30), (0, 1.24)], -0.012), STRAW, None, 0.014, 240, crease=30)
    m.add(_sheet([(-0.34, 1.64), (-0.18, 1.70), (-0.14, 1.90), (0.02, 1.94), (0.16, 1.88), (0.20, 1.70), (0.36, 1.62), (0.18, 1.60), (-0.18, 1.60)], -0.022, 0.030), INK, None, 0.014, 260, crease=30)
    m.add(U(*[cyl((x, 1.52, -0.045), 0.024, 0.010, 0.002, "z") for x in (-0.075, 0.075)], cap((-0.09, 1.38, -0.045), (0.10, 1.41, -0.045), 0.012), cap((-0.13, 1.585, -0.045), (-0.03, 1.555, -0.045), 0.012), cap((0.13, 1.585, -0.045), (0.03, 1.555, -0.045), 0.012)), INK, None, 0.009, 260)
    for r, c in ((0.20, SHELL), (0.135, RED), (0.070, SHELL)):
        m.add(cyl((0, 0.94, -0.028 - 0.03 * (0.24 - r)), r, 0.012, 0.003, "z"), c, None, 0.012, 140)
    m.add(_sheet([(-0.41, 0.52), (0.41, 0.52), (0.41, 0.62), (-0.41, 0.62)], -0.010, 0.026), DWOOD, None, 0.016, 120, crease=30)
    m.add(_sheet([(0.52, 1.44), (0.60, 1.40), (0.86, 1.92), (0.80, 1.96)], -0.004, 0.018), IRON, None, 0.013, 140, crease=30)
    m.bake(reach=0.2).save()


def sw_mum():
    """Tess's mum, also flat. She's only come to see how it's going. DON'T."""
    m = _board("sw_mum", 0.5, 1.7)
    m.add(_sheet([(-0.46, 0.06), (-0.36, 0.72), (-0.42, 1.10), (-0.24, 1.28), (0.24, 1.28), (0.42, 1.10), (0.36, 0.72), (0.46, 0.06)]), PAINT, None, 0.018, 380, crease=30)
    m.add(_sheet([(-0.26, 0.10), (-0.20, 0.84), (0.20, 0.84), (0.26, 0.10)], -0.012, 0.026), SHELL, None, 0.016, 200, crease=30)
    m.add(_sheet([(-0.17, 1.24), (-0.21, 1.44), (-0.16, 1.62), (0.16, 1.62), (0.21, 1.44), (0.17, 1.24), (0, 1.18)], -0.012), STRAW, None, 0.014, 240, crease=30)
    m.add(cyl((0, 1.80, 0), 0.105, 0.030, 0.004, "z") | _sheet([(-0.23, 1.44), (-0.22, 1.66), (-0.10, 1.76), (0.10, 1.76), (0.22, 1.66), (0.23, 1.44), (0.16, 1.58), (-0.16, 1.58)], -0.020, 0.028), IRON, None, 0.014, 300, crease=30)
    m.add(U(*[tor((x, 1.46, -0.046), 0.045, 0.009, "z") for x in (-0.075, 0.075)], cap((-0.03, 1.46, -0.046), (0.03, 1.46, -0.046), 0.008), lock([(-0.09, 1.34, -0.046), (0, 1.30, -0.046), (0.09, 1.34, -0.046)], [0.008, 0.012, 0.008], n=8), *[cyl((x, 1.46, -0.044), 0.014, 0.008, 0.002, "z") for x in (-0.075, 0.075)]), INK, None, 0.0075, 420)
    # The knitting.
    m.add(_sheet([(-0.17, 0.66), (0.15, 0.62), (0.19, 0.98), (-0.14, 1.02)], -0.034, 0.020), CORAL, None, 0.014, 180, crease=30)
    m.add(cap((-0.26, 0.92, -0.060), (0.22, 1.10, -0.060), 0.010) | cap((0.26, 0.90, -0.060), (-0.18, 1.12, -0.060), 0.010), BRASS_, None, 0.009, 160)
    m.bake(reach=0.2).save()


def sw_watcher():
    """Grandmother Stone. She's only resting her eyes."""
    m = Place("sw_watcher")
    f = loft([(-0.2, 1.05, 0.80, 0, 3.0), (0.6, 1.00, 0.78, 0, 2.8), (1.6, 0.84, 0.66, 0, 2.6), (2.3, 0.66, 0.54, 0, 2.4), (2.75, 0.52, 0.46, 0.02, 2.2), (3.4, 0.50, 0.47, 0.02, 2.2), (3.85, 0.30, 0.30, 0.04, 2.0)], 0.06, 2.6)
    # A shawl, then a face, then a bun.
    shawl = both(f.grow(0.075), band(1.30, 2.55, (0, 0.35)), k=0.03).plus(lambda p: -0.022 * np.cos(np.arctan2(p[:, 0], -p[:, 2]) * 17 + p[:, 1] * 3))
    brow = lock([(-0.40, 3.34, -0.36), (-0.20, 3.40, -0.52), (0, 3.33, -0.56), (0.20, 3.40, -0.52), (0.40, 3.34, -0.36)], [0.045, 0.075, 0.05, 0.075, 0.045], n=20)
    nose = U(cap((0, 3.32, -0.52), (0, 3.04, -0.66), 0.050, 0.085), ell((0.06, 3.01, -0.58), (0.055, 0.045, 0.06)).sym(), k=0.03)
    chin = U(ell((0, 2.72, -0.44), (0.22, 0.15, 0.16)), ell((0.26, 3.02, -0.38), (0.15, 0.15, 0.13)).sym(), k=0.05)
    lips = lock([(-0.16, 2.865, -0.45), (0, 2.885, -0.545), (0.16, 2.865, -0.45)], [0.018, 0.032, 0.018], n=12)
    bun = U(ell((0, 3.98, 0.10), (0.26, 0.24, 0.26)).plus(lambda p: -0.016 * np.sin(np.arctan2(p[:, 0], p[:, 2] - 0.10) * 7 + p[:, 1] * 12)), cap((-0.36, 4.06, 0.02), (0.36, 3.96, 0.12), 0.026), k=0.02)
    sock = ell((0.185, 3.21, -0.52), (0.115, 0.070, 0.10)).sym()
    g = cut(U(f, shawl, brow, nose, chin, k=0.05), sock, k=0.03)
    g = rough(U(g, lips, bun, k=0.03), 0.013, 6.0, 2.0)
    marks = U(curl(0, 0.72, 0.36, 2.5, 0.026), curl(-0.52, 0.42, 0.13, 1.6, 0.018), curl(0.52, 0.42, 0.13, 1.6, 0.018, 0, -1))
    g, gl = carve(g, both(marks, below(1.2)), 0.0, 0.030)
    lo, hi = (-1.3, -0.3, -1.1), (1.3, 4.4, 1.1)
    m.add(g, STONE, None, 0.034, 6400, lo=lo, hi=hi, tone=tone(0.80, 1.10, 0.0, 3.6), crease=36)
    m.add(gl, DSTONE, None, 0.022, 900, lo=lo, hi=hi, tone=flat(0.8))
    m.add(ell((0.185, 3.21, -0.455), (0.085, 0.050, 0.055)).sym(), GLOW, None, 0.014, 260, lo=lo, hi=hi)
    m.add(both(moss_on(g, 4.10, 0.04, 0.20, 1.0), above(3.72)), MOSS, None, 0.040, 700, lo=lo, hi=hi)
    m.add(both(moss_on(g, 0.10, 0.06, 0.22, 4.0), below(0.60)), MOSS, None, 0.045, 900, lo=lo, hi=hi)
    done(m, 0.9)


def sw_flag():
    """Been here, done that. It stands in a socket so the wind can't have it."""
    m = Model("sw_flag")
    m.add(rock_((0, 0.10, 0), (0.24, 0.16, 0.24), 51, 0.05), STONE, None, 0.026, 220, crease=34)
    m.add(cap((0, 0.2, 0), (0, 2.05, 0), 0.026, 0.020) | ell((0, 2.08, 0), 0.045), WOOD, None, 0.016, 240)
    fl = lock([(0.02, 1.82, 0), (0.26, 1.86, 0.05), (0.52, 1.76, -0.04), (0.84, 1.80, 0.03)], [0.20, 0.19, 0.15, 0.02], 0.10, (0, 0, 1), 16)
    m.add(fl, RED, None, 0.018, 420)
    m.bake(reach=0.3).save()


def sw_spoon():
    """Silver. One of six. There's always one missing."""
    m = Model("sw_spoon")
    m.add(U(ell((0, 0.62, 0), (0.115, 0.165, 0.040)) - ell((0, 0.63, -0.050), (0.095, 0.140, 0.045)), lock([(0, 0.48, 0.0), (0, 0.28, 0.022), (0, 0.02, 0.0)], [0.022, 0.018, 0.040], 0.5, (0, 0, 1), 16), k=0.02), IRON, None, 0.0095, 760, tone=flat(1.0))
    f = curl(0, 0.03, 0.026, 1.4, 0.006)
    m.add(both(flatten(f, 0.0), band(-0.1, 0.1)) & F(lambda p: np.abs(p[:, 2]) - 0.024), BRASS_, None, 0.006, 200)
    m.bake(reach=0.1).save()


def hat_wig():
    """Horsehair, mostly. The horse has asked for it back."""
    from make_gear import _hat, _seat
    m = _hat("hat_wig")
    c = (0, 1.80, 0.02)
    cap_ = both(ell(c, (0.248, 0.262, 0.262)) - ell(c, (0.215, 0.228, 0.228)), F(lambda p: 1.80 - p[:, 1] - 0.55 * (p[:, 2] + 0.16)), k=0.01)
    rolls = []
    for s in (-1, 1):
        for k in range(5):
            y, z = 1.905 - 0.072 * k, -0.045 + 0.032 * k
            rolls.append(cap((s * 0.205, y, z - 0.040), (s * 0.232, y, z + 0.085), 0.041).plus(lambda p, y=y, x=s * 0.22: -0.004 * np.sin(np.arctan2(p[:, 1] - y, p[:, 0] - x) * 2 + p[:, 2] * 85)))
    for k in range(4):
        a = -0.62 + 0.42 * k
        for r in (0,):
            rolls.append(cap((a * 0.36 - 0.045, 2.035 - 0.05 * a * a, -0.085), (a * 0.36 + 0.045, 2.035 - 0.05 * a * a, -0.085), 0.040))
    for k in range(3):
        rolls.append(cap((-0.15, 2.010 - 0.085 * k, 0.185 + 0.045 * k), (0.15, 2.010 - 0.085 * k, 0.185 + 0.045 * k), 0.050).plus(lambda p: -0.004 * np.sin(p[:, 0] * 70)))
    f = U(cap_, *rolls, k=0.012)
    m.add(f, WHITE_, None, 0.0085, 3600, tone=clumps(rolls, 0.06, 3, 0.95))
    tail = [lock([(s * 0.03, 1.80, 0.275), (s * 0.05, 1.68, 0.315), (s * 0.045, 1.55, 0.300)], [0.026, 0.034, 0.020], n=12) for s in (-1, 1)]
    m.add(U(*tail).plus(lambda p: -0.004 * np.sin(p[:, 1] * 95)), WHITE_, None, 0.0085, 620, tone=flat(0.95))
    m.add(U(ell((0.055, 1.80, 0.300), (0.055, 0.032, 0.020), (0, 0, 14)).sym(), ell((0, 1.80, 0.306), (0.020, 0.022, 0.018))), 10, None, 0.0075, 260)
    m.bake(reach=0.12).save()


def arm_gavel():
    """The Adjudicator's. It isn't for you. It's yours now."""
    m = Model("arm_gavel")
    W, WR, LEATHER_, BR, AC, ST, WH = 0, 1, 7, 8, 9, 11, 15
    m.add(lock([(0, 0.006, 0.42), (0, -0.004, 0.20), (0, 0.004, -0.20), (0, 0.0, -0.86)], [0.026, 0.0215, 0.0225, 0.026], n=26), W, vox=0.0068, tris=460, tone=lambda p: 0.92 + 0.10 * np.sin(p[:, 2] * 31 + p[:, 1] * 40))
    m.add(wrap((0, 0.002, 0.24), (0, 0.0, -0.08), 0.0275, 200), LEATHER_, vox=0.0060, tris=460)
    head = rev((0, 0, -0.90), [(0, -0.285), (0.128, -0.285), (0.140, -0.265), (0.140, -0.205), (0.112, -0.180), (0.104, 0.0), (0.112, 0.180), (0.140, 0.205), (0.140, 0.265), (0.128, 0.285), (0, 0.285)], 0.010)
    head = rough(head, 0.0035, 38.0, 2.0)
    m.add(head, ST, vox=0.0110, tris=1500, tone=lambda p: 0.70 + 0.12 * sm_(0.1, 0.28, np.abs(p[:, 1])), crease=34)
    q = lambda f, s: F(lambda p: f(np.stack((p[:, 0], p[:, 2] + 0.90, -s * p[:, 1]), 1)))
    for s in (-1, 1):
        spiral = both(flatten(curl(0, 0, 0.088, 1.9, 0.0085), 0.0), F(lambda p: np.abs(p[:, 2] + 0.284) - 0.007))
        m.add(q(spiral, s), WH, vox=0.0068, tris=520)
    m.add(U(*[tor((0, y, -0.90), 0.108, 0.015) for y in (-0.150, 0.150)], rev((0, 0, -0.775), [(0, -0.030), (0.040, -0.030), (0.034, 0.030), (0, 0.030)], 0.005, (-90, 0, 0)), rev((0, 0, -1.022), [(0, -0.018), (0.030, -0.018), (0.024, 0.018), (0, 0.018)], 0.005, (-90, 0, 0)), rev((0, 0.004, 0.42), [(0, -0.016), (0.036, -0.014), (0.036, 0.014), (0, 0.016)], 0.004, (-90, 0, 0))), BR, vox=0.0068, tris=900)
    m.add(tail_(0.40), AC, vox=0.0062, tris=360)
    m.bake(reach=0.18).save()


def tail_(z):
    from make_arms import tails
    return tails(z)


def sm_(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


# ------------------------------------------------------------------ the party in question
def adjudicator():
    """Sixteen stones' worth of opinion. It hasn't any legs; it's never had to go to anybody."""
    J = {"base": (None, (0, 0.0, 0)), "body": ("base", (0, 0.75, 0)), "chest": ("body", (0, 1.60, 0)), "head": ("chest", (0, 3.02, -0.05)), "jaw": ("head", (0, 3.12, -0.30)), "chain": ("chest", (0, 2.62, -0.62))}
    for s, x in (("r", 1), ("l", -1)):
        J["arm_" + s] = ("chest", (x * 1.10, 2.55, 0.0))
        J["fore_" + s] = ("arm_" + s, (x * 1.42, 1.72, 0.0))
        J["hand_" + s] = ("fore_" + s, (x * 1.50, 0.98, 0.0))
    J["gavel"] = ("hand_r", (1.50, 0.80, 0.0))
    J["slate"] = ("hand_l", (-1.50, 0.80, -0.10))
    for k in range(4):
        J["tab_%d" % k] = ("body", (0.86 * math.sin(k * math.pi / 2 + 0.785), 1.35, -0.72 * math.cos(k * math.pi / 2 + 0.785)))
    m = Model("adjudicator", J)
    A = dict(lo=(-2.4, -0.1, -1.6), hi=(2.4, 5.0, 1.6))
    # What it stands on: a millstone that's thought about it.
    base = rough(U(rev((0, 0, 0), [(0, 0.02), (0.98, 0.02), (1.06, 0.10), (1.06, 0.36), (0.94, 0.46), (0, 0.46)], 0.03), k=0.0), 0.014, 5.0)
    base = cut(base, U(*[box((math.sin(a) * 1.06, 0.23, -math.cos(a) * 1.06), (0.035, 0.30, 0.10), 0.01, (0, -math.degrees(a), 0)) for a in np.linspace(0, math.tau, 17)[:-1]]), k=0.015)
    m.add(base, DSTONE, "base", 0.045, 1400, tone=flat(1.3), crease=34, **A)
    m.add(tor((0, 0.50, 0), 0.80, 0.055), GLOW, "base", 0.034, 420, **A)
    # The robe: slabs, hung in rows, with daylight between it and the millstone.
    robe = loft([(0.62, 0.92, 0.80, 0, 2.6), (1.1, 0.80, 0.68, 0, 2.6), (1.70, 0.70, 0.56, 0, 2.6)], 0.05, 2.6).plus(lambda p: -0.045 * np.cos(np.arctan2(p[:, 0], -p[:, 2]) * 11) * np.clip((1.7 - p[:, 1]) / 0.9, 0, 1))
    m.add(rough(robe, 0.012, 6.0, 1.0), STONE, "body", 0.040, 1900, tone=tone(0.72, 0.96, 0.6, 1.7), crease=36, **A)
    for k in range(4):
        a = k * math.pi / 2 + 0.785
        c = np.array((0.90 * math.sin(a), 1.02, -0.80 * math.cos(a)))
        sl = rock_(tuple(c), (0.34, 0.42, 0.075), 60 + k, 0.04, (0, -math.degrees(a), 0))
        m.add(rough(sl, 0.010, 8.0), DSTONE, "tab_%d" % k, 0.030, 460, tone=flat(1.35), crease=34, **A)
    # Chest: one of the sixteen, turned sideways and told it was shoulders.
    ch = loft([(1.52, 0.66, 0.50, 0, 2.8), (2.05, 0.92, 0.60, -0.02, 2.8), (2.58, 1.04, 0.62, -0.02, 2.8), (2.90, 0.78, 0.50, 0.0, 2.6), (3.04, 0.40, 0.34, 0.0, 2.2)], 0.06, 2.8)
    mk = U(curl(0.52, 2.30, 0.20, 1.9, 0.024), curl(-0.52, 2.30, 0.20, 1.9, 0.024, 0, -1), cap((-0.74, 1.86, 0), (-0.26, 1.86, 0), 0.016), cap((0.26, 1.86, 0), (0.74, 1.86, 0), 0.016))
    ch, gl = carve(rough(ch, 0.014, 5.0, 3.0), mk, 0.0, 0.032)
    m.add(ch, STONE, "chest", 0.036, 3000, tone=tone(0.84, 1.08, 1.5, 3.0), crease=36, **A)
    m.add(gl, GLOW, "chest", 0.022, 1100, **A)
    m.add(both(moss_on(ch, 2.98, 0.045, 0.30, 2.0), F(lambda p: 0.40 - np.abs(p[:, 0]))), MOSS, "chest", 0.045, 900, **A)
    # Two bands at the collar, and a chain of office made of other people's medals.
    m.add(U(box((-0.10, 2.66, -0.655), (0.075, 0.27, 0.030), 0.018, (8, 0, -5)), box((0.10, 2.66, -0.655), (0.075, 0.27, 0.030), 0.018, (8, 0, 5))), WHITE_, "chest", 0.022, 420, **A)
    ch_ = []
    for k in range(11):
        t = (k - 5) / 5.0
        ch_.append(cyl((t * 0.66, 2.22 + 0.50 * t * t, -0.72 + 0.16 * t * t), 0.082, 0.022, 0.008, "z", (0, -t * 22, 0)))
    m.add(U(*ch_), BRASS_, "chain", 0.018, 1500, **A)
    # The head. Long, tired, and not cross with you, only disappointed.
    hd = U(ell((0, 3.62, -0.02), (0.40, 0.56, 0.42)), ell((0, 3.30, -0.12), (0.31, 0.30, 0.34)), k=0.10)
    brow = lock([(-0.34, 3.72, -0.27), (-0.17, 3.80, -0.43), (0, 3.72, -0.46), (0.17, 3.80, -0.43), (0.34, 3.72, -0.27)], [0.045, 0.070, 0.05, 0.070, 0.045], n=20)
    nose = U(cap((0, 3.72, -0.42), (0, 3.38, -0.60), 0.045, 0.080), ell((0.06, 3.35, -0.51), (0.05, 0.042, 0.06)).sym(), k=0.03)
    bags = U(ell((0.175, 3.475, -0.375), (0.10, 0.050, 0.06)).sym(), ell((0.27, 3.32, -0.28), (0.11, 0.17, 0.12)).sym(), k=0.03)
    f = U(hd, brow, nose, bags, k=0.05)
    f = cut(f, ell((0.170, 3.60, -0.43), (0.110, 0.060, 0.10)).sym(), k=0.025)
    f = cut(f, box((0, 3.10, -0.40), (0.26, 0.085, 0.24), 0.02), k=0.02)
    m.add(rough(f, 0.008, 8.0, 5.0), STONE, "head", 0.026, 3000, tone=tone(0.92, 1.12, 3.0, 4.0), crease=36, **A)
    m.add(ell((0.170, 3.595, -0.375), (0.078, 0.040, 0.05)).sym(), GLOW, "head", 0.014, 240, **A)
    jaw = U(ell((0, 3.06, -0.24), (0.27, 0.10, 0.24)), ell((0, 3.02, -0.42), (0.13, 0.085, 0.09)), lock([(-0.16, 3.13, -0.40), (0, 3.145, -0.48), (0.16, 3.13, -0.40)], [0.02, 0.036, 0.02], n=10), k=0.05)
    m.add(rough(jaw, 0.006, 9.0), STONE, "jaw", 0.022, 620, tone=flat(0.98), **A)
    # The wig, which is also stone, and also doesn't suit it.
    crown = both(ell((0, 3.70, 0.05), (0.49, 0.62, 0.50)), F(lambda p: 3.74 - p[:, 1] - 0.62 * (p[:, 2] + 0.10)), k=0.03)
    rolls, mk = [], []
    for s in (-1, 1):
        for k in range(6):
            x, y = s * (0.53 + 0.05 * k + 0.02 * math.sin(k * 2)), 4.02 - 0.235 * k
            rolls.append(cyl((x, y, 0.02 + 0.03 * k), 0.128, 0.30, 0.04, "z"))
            mk.append(curl(x, y, 0.092, 1.5, 0.015, 0.4, s))
    for k in range(5):
        a = (k - 2) * 0.24
        rolls.append(cyl((a, 4.24 - 0.55 * a * a, -0.04), 0.125, 0.27, 0.04, "z"))
        mk.append(curl(a, 4.24 - 0.55 * a * a, 0.090, 1.5, 0.015, 0.4, 1 if k > 2 else -1))
    for k in range(4):
        rolls.append(cap((-0.34, 4.12 - 0.24 * k, 0.42 + 0.05 * k), (0.34, 4.12 - 0.24 * k, 0.42 + 0.05 * k), 0.135))
    wig = U(crown, U(*rolls, k=0.02), k=0.05)
    wig, gl = carve(rough(wig, 0.006, 9.0), U(*mk), 0.0, 0.022)
    m.add(wig, WHITE_, "head", 0.028, 5200, tone=clumps(rolls, 0.07, 3, 0.88), crease=36, **A)
    m.add(gl, DSTONE, "head", 0.016, 1500, tone=flat(0.8), **A)
    # Arms: drums, not touching. It's held together by procedure.
    for s, x, b in (("r", 1, 0), ("l", -1, 10)):
        m.add(rough(ell((x * 1.16, 2.62, 0), (0.36, 0.33, 0.38)), 0.02, 6.0, b), DSTONE, "arm_" + s, 0.034, 700, tone=flat(1.35), group="arm" + s, **A)
        up = rock_((x * 1.28, 2.08, 0), (0.235, 0.26, 0.24), 70 + b, 0.07, (0, 0, x * 14))
        fo = [rock_((x * 1.44, 1.54, 0), (0.225, 0.155, 0.235), 71 + b, 0.06, (0, 12, x * 5)), rock_((x * 1.48, 1.18, 0), (0.265, 0.145, 0.275), 72 + b, 0.06, (0, -9, x * 3))]
        m.add(rough(up, 0.012, 7.0), STONE, "arm_" + s, 0.030, 520, tone=flat(0.98), crease=34, group="arm" + s, **A)
        fo_, gl = carve(rough(U(*fo), 0.012, 7.0), curl(x * 1.46, 1.36, 0.16, 1.8, 0.018, 0, x), 0.0, 0.026)
        m.add(fo_, STONE, "fore_" + s, 0.030, 900, tone=clumps(fo, 0.1, 2, 1.02), crease=34, group="arm" + s, **A)
        m.add(gl, GLOW, "fore_" + s, 0.018, 360, group="arm" + s, **A)
        fist = U(box((x * 1.50, 0.82, 0), (0.185, 0.150, 0.20), 0.05), *[box((x * 1.50 + dx, 0.80, -0.195), (0.050, 0.125, 0.055), 0.025) for dx in (-0.135, -0.022, 0.091)], box((x * 1.50 - x * 0.20, 0.86, -0.06), (0.05, 0.075, 0.12), 0.03), k=0.012)
        m.add(rough(fist, 0.008, 9.0), DSTONE, "hand_" + s, 0.026, 620, tone=flat(1.4), crease=34, group="arm" + s, **A)
    # The gavel sticks out in front. You'll have noticed.
    m.add(cap((1.50, 0.80, 0.42), (1.50, 0.80, -1.02), 0.060, 0.055), DWOOD, "gavel", 0.026, 320, tone=flat(1.2), group="gav", **A)
    hd = rev((1.50, 0.80, -1.18), [(0, -0.50), (0.255, -0.50), (0.275, -0.47), (0.275, -0.36), (0.215, -0.31), (0.200, 0.0), (0.215, 0.31), (0.275, 0.36), (0.275, 0.47), (0.255, 0.50), (0, 0.50)], 0.02)
    m.add(rough(hd, 0.008, 9.0), STONE, "gavel", 0.032, 1100, tone=flat(1.0), crease=34, group="gav", **A)
    m.add(U(*[tor((1.50, 0.80 + y, -1.18), 0.208, 0.034) for y in (-0.24, 0.24)]), BRASS_, "gavel", 0.024, 520, group="gav", **A)
    # And the marks, on a slate. There's a number on it. It isn't a big number.
    sl = box((-1.50, 0.98, -0.34), (0.34, 0.44, 0.035), 0.02)
    m.add(sl, INK, "slate", 0.026, 360, tone=flat(2.6), crease=34, group="sla", **A)
    m.add(U(*[box((-1.50, 0.98 + y, -0.34), (0.38, 0.035, 0.050), 0.012) for y in (-0.44, 0.44)], *[box((-1.50 + x, 0.98, -0.34), (0.035, 0.47, 0.050), 0.012) for x in (-0.35, 0.35)]), WOOD, "slate", 0.022, 420, crease=34, group="sla", **A)
    m.bake(rays=44, reach=0.8).save()


ALL = [sw_stone, sw_medal, sw_wedge, sw_boss, sw_post, sw_plate, sw_bird, sw_raider, sw_mum, sw_watcher, sw_flag, sw_spoon, hat_wig, arm_gavel, adjudicator]

if __name__ == "__main__":
    bpy.ops.wm.read_factory_settings(use_empty=True)
    if "--only" in sys.argv:
        for name in sys.argv[sys.argv.index("--only") + 1].split(","):
            globals()[name]()
    else:
        for f in ALL:
            f()
    print("TRIALS DONE")
