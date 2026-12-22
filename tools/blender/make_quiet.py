# The Quiet: a drowned town, the bell you go down in, and who lives there now (see sdfkit.py).
#   blender -b --python make_quiet.py -- --only dive_bell,sexton
# Scenery slots are dress.gd's: 0 stone, 1 dark stone, 2 weed, 3 wood, 4 dark wood, 5 glow,
# 6 leaf, 7 red, 8 brass, 9 paint, 10 ink, 11 iron, 12 shell, 13 straw, 14 coral, 15 white.
# The Sexton and its steeple are drawn at a quarter of their size.
import os
import sys

sys.path.append(os.path.dirname(os.path.abspath(__file__)))
from make_people import *
from make_beasts import flat, tone, chunk, moss_on, crust, eyeball
from make_isles import grain, rough
from sdfkit import _n

STONE, DSTONE, WEED, WOOD, DWOOD, GLOW, LEAF, RED, BRASS_, PAINT, INK, IRON, SHELL, STRAW, CORAL, WHITE_ = range(16)
RT = lambda a, r, y=0.0, z=0.0: (math.sin(a) * r, y, z - math.cos(a) * r)


# ------------------------------------------------------------------ the way down
def dive_bell():
    """Copper, riveted, dented, with a bench inside. Rim at y = 0, open at the bottom."""
    m = Model("dive_bell")
    prof = [(0.00, 2.62), (0.42, 2.58), (0.80, 2.38), (1.02, 2.02), (1.12, 1.50), (1.20, 0.60), (1.32, 0.10), (1.40, 0.00), (1.32, -0.02), (1.24, 0.06), (1.12, 0.60), (1.04, 1.48), (0.94, 1.96), (0.72, 2.28), (0.38, 2.46), (0.00, 2.50)]
    skin = rev((0, 0, 0), prof, 0.01).plus(lambda p: 0.006 * np.sin(np.arctan2(p[:, 0], p[:, 2]) * 7 + p[:, 1] * 3) * np.sin(p[:, 1] * 5))
    ports = [cyl((math.sin(a) * 1.08, 1.42, -math.cos(a) * 1.08), 0.23, 0.30, 0.01, "z", (0, -math.degrees(a), 0)) for a in np.linspace(0, math.tau, 5)[:-1]]
    door = both(box((0, 0.62, 1.2), (0.42, 0.70, 0.5), 0.06), above(-0.2))
    m.add(cut(cut(skin, U(*ports)), door, 0.01), BRASS_, vox=0.026, tris=5200, lo=(-1.5, -0.1, -1.5), hi=(1.5, 2.75, 1.5), tone=tone(0.72, 1.06, 0.0, 2.4))
    m.add(U(*[tor((math.sin(a) * 1.115, 1.42, -math.cos(a) * 1.115), 0.245, 0.040, "z", (0, -math.degrees(a), 0)) for a in np.linspace(0, math.tau, 5)[:-1]]), IRON, vox=0.016, tris=1500)
    m.add(U(*[cyl((math.sin(a) * 1.095, 1.42, -math.cos(a) * 1.095), 0.225, 0.012, 0.004, "z", (0, -math.degrees(a), 0)) for a in np.linspace(0, math.tau, 5)[:-1]]), GLOW, vox=0.016, tris=360, tone=flat(0.7))
    m.add(U(*[tor((0, y, 0), r, 0.030, "y") for y, r in ((0.12, 1.325), (0.98, 1.180), (1.90, 1.075))]) - door.grow(0.02), IRON, vox=0.018, tris=1700)
    m.add(U(*[ell((math.sin(a) * r, y, math.cos(a) * r), 0.024) for y, r in ((0.24, 1.305), (1.08, 1.180), (1.80, 1.100)) for a in np.linspace(0, math.tau, 25)[:-1] if not (y < 1.3 and math.cos(a) > 0.90)]), BRASS_, vox=0.011, tris=2200, tone=flat(1.15))
    m.add(U(tor((0, 2.78, 0), 0.16, 0.038, "z"), cyl((0, 2.62, 0), 0.20, 0.035, 0.01)), IRON, vox=0.014, tris=420)
    m.add(both(both(tor((0, 0.62, 0), 0.92, 0.10, "y", squash=(1, 1)), band(0.56, 0.66)), F(lambda p: p[:, 2] - 0.45)), WOOD, vox=0.020, tris=420)
    for k in range(5):
        a = k * math.tau / 5 + 0.62
        m.add(lock([(math.sin(a) * 1.34, 0.06, math.cos(a) * 1.34), (math.sin(a) * 1.38, -0.10, math.cos(a) * 1.38), (math.sin(a) * 1.36, -0.30, math.cos(a) * 1.36)], [0.07, 0.12, 0.10], n=8), IRON, vox=0.018, tris=160)
    m.bake(reach=0.8).save()


def _town_bell(m, y, s, slot=BRASS_):
    pr = [(0, 0.98), (0.20, 0.96), (0.34, 0.84), (0.40, 0.62), (0.46, 0.34), (0.60, 0.10), (0.66, 0.0), (0.60, -0.01), (0.52, 0.10), (0.38, 0.34), (0.32, 0.62), (0.26, 0.80), (0, 0.88)]
    m.add(rev((0, y, 0), [(a * s, b * s) for a, b in pr], 0.004), slot, vox=0.017 * max(s, 0.5), tris=1500, tone=tone(0.74, 1.10, y, y + s))
    m.add(U(tor((0, y + 0.16 * s, 0), 0.555 * s, 0.020 * s, "y"), tor((0, y + 0.72 * s, 0), 0.385 * s, 0.018 * s, "y")), slot, vox=0.011 * max(s, 0.5), tris=700, tone=flat(1.2))
    m.add(U(cap((0, y + 0.8 * s, 0), (0, y + 0.02 * s, 0), 0.030 * s), ell((0, y - 0.02 * s, 0), 0.105 * s)), IRON, vox=0.014 * max(s, 0.5), tris=260)


def bell_post():
    """A chapel bell on a stone post with an iron arm: hit it."""
    m = Model("bell_post")
    post = U(chunk((0, 0.14, 0), (0.44, 0.16, 0.44), 3), chunk((0, 0.95, 0), (0.24, 0.78, 0.24), 5), chunk((0, 1.80, 0), (0.33, 0.13, 0.33), 7), k=0.02)
    m.add(post, STONE, vox=0.026, tris=1100, tone=tone(0.70, 1.05, 0.0, 1.9))
    m.add(moss_on(post, 1.86, 0.03, 0.22, 2.0), WEED, vox=0.024, tris=560)
    m.add(U(lock([(0, 1.90, 0), (0, 2.60, 0), (0, 3.02, -0.28), (0, 2.98, -0.86)], [0.065, 0.055, 0.050, 0.045], n=18), lock([(0, 2.12, -0.02), (0, 2.42, -0.22), (0, 2.78, -0.30)], [0.030, 0.034, 0.026], n=10), ell((0, 2.98, -0.90), 0.070)), IRON, vox=0.018, tris=620)
    m.bake(reach=0.4, ground=0.0).save()


def chapel_bell():
    """Hangs from its crown at the origin so it can swing."""
    m = Model("chapel_bell")
    _town_bell(m, -1.02, 0.86)
    m.add(U(tor((0, -0.06, 0), 0.075, 0.024, "x"), cyl((0, -0.16, 0), 0.11, 0.05, 0.01)), IRON, vox=0.011, tris=320)
    m.bake(reach=0.3).save()


# ------------------------------------------------------------------ garden
def _kelp(name, seed, n, high):
    m = Model(name)
    g = np.random.default_rng(seed)
    st, bl, pods = [], [], []
    for k in range(n):
        a = k * 2.4 + g.random()
        r = 0.10 + 0.22 * g.random()
        h = high * (0.70 + 0.30 * g.random())
        ph = g.random() * 6
        pt = [(math.cos(a) * r + 0.16 * math.sin(t * 4.2 + ph), t * h, math.sin(a) * r + 0.13 * math.cos(t * 3.6 + ph)) for t in np.linspace(0, 1, 7)]
        st.append(lock(pt, [0.030, 0.028, 0.026, 0.024, 0.020, 0.015, 0.006], n=22))
        C = spline(np.array(pt), 60)
        for i in range(5, 58, 5):
            q = C[i]
            b = i * 2.39 + ph
            L = 0.46 * (1.0 - 0.45 * i / 60)
            d = np.array((math.cos(b), 0.55, math.sin(b)))
            bl.append(lock([tuple(q), tuple(q + d * L * 0.5 + (0, 0.04, 0)), tuple(q + d * L * (1, 0.9, 1) + (0, 0.02, 0))], [0.020, 0.072, 0.006], 0.20, (-math.sin(b), 0.2, math.cos(b)), 8))
            if i % 2:
                pods.append(ell(tuple(q + d * 0.05), (0.030, 0.042, 0.030)))
    lo, hi = (-1.1, -0.05, -1.1), (1.1, high + 0.3, 1.1)
    m.add(U(*st), WEED, vox=0.020, tris=700, lo=lo, hi=hi, tone=lambda p: 0.70 + 0.4 * p[:, 1] / high)
    m.add(U(*bl), LEAF, vox=0.021, tris=2100, lo=lo, hi=hi, tone=lambda p: 0.66 + 0.55 * p[:, 1] / high)
    m.add(U(*pods), STRAW, vox=0.016, tris=520, lo=lo, hi=hi)
    m.bake(reach=0.3, ground=0.0).save()


def kelp_a():
    _kelp("kelp_a", 4, 3, 3.1)


def kelp_b():
    _kelp("kelp_b", 9, 2, 2.0)


def coral_tube():
    """A cluster of organ-pipe sponges."""
    m = Model("coral_tube")
    g = np.random.default_rng(6)
    t, inn = [], []
    for k in range(9):
        a = k * 2.4
        r = 0.09 * math.sqrt(k) + 0.04
        h = 0.95 - 0.07 * k + 0.2 * g.random()
        b = np.array((math.cos(a) * r, 0, math.sin(a) * r))
        q = b * 2.3 + (0, h, 0)
        rr = 0.085 + 0.03 * g.random()
        t.append(cap(tuple(b), tuple(q), rr * 0.8, rr))
        inn.append(cap(tuple(b * 1.7 + (0, h * 0.55, 0)), tuple(q + (0, rr * 1.2, 0)), rr * 0.45, rr * 0.66))
    m.add(cut(U(*t, k=0.03), U(*inn), 0.01).plus(lambda p: -0.004 * np.sin(p[:, 1] * 60)), CORAL, vox=0.019, tris=2000, lo=(-0.9, -0.04, -0.9), hi=(0.9, 1.5, 0.9), tone=tone(0.62, 1.16, 0.0, 1.1))
    m.bake(reach=0.25, ground=0.0).save()


def _valve(m, up):
    """One half of a giant clam, hinged at the back (z = 0.55)."""
    rib = lambda p: np.abs(np.sin(np.arctan2(p[:, 0], 0.62 - p[:, 2]) * 7.0))
    s = 1.0 if up else -1.0
    dome = ell((0, 0, 0), (0.92, 0.46, 0.66)).plus(lambda p: -0.050 * rib(p) * np.clip(np.hypot(p[:, 0], p[:, 2] - 0.6), 0, 1.2))
    lip = F(lambda p: s * (0.075 * (rib(p) * 2 - 1) * np.clip(np.hypot(p[:, 0], p[:, 2] - 0.6), 0, 1.0) - p[:, 1]))
    half = both(dome, lip, k=0.01)
    m.add(cut(half, ell((0, s * -0.02, -0.02), (0.80, 0.36, 0.54)), 0.02), SHELL, vox=0.021, tris=2000, tone=lambda p: 0.72 + 0.34 * rib(p))
    m.add(both(both(ell((0, s * -0.02, -0.02), (0.83, 0.385, 0.565)) - ell((0, s * -0.02, -0.02), (0.78, 0.33, 0.52)), lip), half.grow(0.04)), CORAL, vox=0.021, tris=900, tone=flat(1.0))


def clam():
    m = Model("clam")
    _valve(m, False)
    fold = both(tor((0, 0.02, -0.02), 0.58, 0.10, "y", squash=(1.32, 0.92)).plus(lambda p: -0.035 * np.sin(np.arctan2(p[:, 0], p[:, 2]) * 13)), F(lambda p: p[:, 2] - 0.42))
    m.add(fold, PAINT, vox=0.020, tris=900)
    m.bake(reach=0.4).save()


def clam_lid():
    m = Model("clam_lid", origin=(0, 0, 0.55))
    _valve(m, True)
    m.bake(reach=0.4).save()


# ------------------------------------------------------------------ the town
def _cobble(f, s=0.30, amp=0.022):
    """Courses of block, a little proud of the joints."""
    def fn(p):
        row = np.floor(p[:, 1] / s)
        u = (np.where(np.abs(p[:, 0]) * 0.94 > np.abs(p[:, 2]), p[:, 2], p[:, 0]) + 0.5 * s * (row % 2) + 0.13 * np.sin(row * 7)) / (s * 1.7)
        a = np.abs(p[:, 1] / s - row - 0.5) * 2
        b = np.abs(u - np.floor(u) - 0.5) * 2
        edge = np.maximum(np.clip((a - 0.78) / 0.22, 0, 1), np.clip((b - 0.86) / 0.14, 0, 1))
        return amp * edge - amp * 0.5 * np.sin(row * 3.7 + np.floor(u) * 5.1)
    return f.plus(fn)


def _slates(z0, y0, z1, y1, hx, n, seed, gone=0.16):
    """Rows of slate up one slope."""
    g = np.random.default_rng(seed)
    out = []
    ang = math.degrees(math.atan2(y1 - y0, z1 - z0))
    for r in range(n):
        t = (r + 0.5) / n
        k = 0
        x = -hx + 0.1 * (r % 2)
        while x < hx:
            w = 0.30 + 0.16 * g.random()
            if g.random() > gone:
                out.append(box((x + w * 0.5, y0 + (y1 - y0) * t + 0.03, z0 + (z1 - z0) * t), (w * 0.47, 0.024, (abs(z1 - z0) / n) * 0.72), 0.010, (-ang if z1 > z0 else -ang, 0, (g.random() - 0.5) * 5)))
            x += w
            k += 1
    return out


def _house(name, w, d, h, rise, seed, hole):
    """A drowned cottage you can swim into: door in the front (z = -d), windows, a holed roof."""
    m = Model(name)
    g = np.random.default_rng(seed)
    lo, hi = (-w - 0.5, -0.1, -d - 0.5), (w + 0.5, h + rise + 0.8, d + 0.5)
    gable = ext((0, h, 0), [(-d - 0.02, 0), (d + 0.02, 0), (0, rise)], w, 0.0, "x") if False else F(lambda p: np.maximum(np.maximum(np.abs(p[:, 0]) - w, h - 0.05 - p[:, 1]), (p[:, 1] - h) + np.abs(p[:, 2]) * rise / d - rise))
    outer = U(both(box((0, h * 0.5, 0), (w, h * 0.5 + 0.02, d)), above(-0.05)), gable)
    inner = U(box((0, h * 0.5 - 0.05, 0), (w - 0.30, h * 0.5 + 0.30, d - 0.30)), F(lambda p: np.maximum(np.maximum(np.abs(p[:, 0]) - w + 0.30, h - 0.4 - p[:, 1]), (p[:, 1] - h) + np.abs(p[:, 2]) * rise / d - rise + 0.42)))
    door = U(box((0, 1.05, -d), (0.72, 1.10, 0.8)), cyl((0, 2.10, -d), 0.72, 0.8, 0.0, "z"))
    wins = [U(box((x, 1.75, z), (0.36, 0.42, 0.7)), cyl((x, 2.10, z), 0.36, 0.7, 0.0, "z")) for x in (-w * 0.62, w * 0.62) for z in (-d, d)] + [box((s * w, 1.85, 0), (0.7, 0.46, 0.40)) for s in (-1, 1)]
    bite = U(*[ell(c, r) for c, r in hole])
    wall = cut(cut(cut(_cobble(outer), inner), U(door, *wins), 0.02), rough(bite, 0.12, 5.0, seed), 0.05)
    m.add(wall, STONE, vox=0.050, tris=6500, lo=lo, hi=hi, tone=lambda p: 0.72 + 0.30 * sm(0.0, h, p[:, 1]) + 0.05 * np.sin(np.floor(p[:, 1] / 0.3) * 9))
    frame = U(*[tor((x, 2.10, s * (d + 0.02)), 0.40, 0.055, "z") & above(2.08) for x in (-w * 0.62, w * 0.62) for s in (-1, 1)], *[box((x + q * 0.41, 1.72, s * (d + 0.02)), (0.055, 0.42, 0.06), 0.01) for x in (-w * 0.62, w * 0.62) for s in (-1, 1) for q in (-1, 1)],
              *[box((x, 1.30, s * (d + 0.06)), (0.52, 0.06, 0.12), 0.02) for x in (-w * 0.62, w * 0.62) for s in (-1, 1)], tor((0, 2.10, -d - 0.02), 0.78, 0.075, "z") & above(2.08), box((-0.79, 1.02, -d - 0.02), (0.075, 1.08, 0.08), 0.01), box((0.79, 1.02, -d - 0.02), (0.075, 1.08, 0.08), 0.01))
    m.add(cut(frame, bite), WHITE_, vox=0.030, tris=2200, lo=lo, hi=hi, tone=flat(0.80))
    sl = _slates(-d - 0.28, h - 0.24, 0.02, h + rise + 0.04, w + 0.22, 9, seed) + _slates(d + 0.28, h - 0.24, -0.02, h + rise + 0.04, w + 0.22, 9, seed + 1)
    m.add(cut(U(*sl), bite.grow(0.25)), PAINT, vox=0.030, tris=5200, lo=lo, hi=hi, tone=lambda p: 0.80 + 0.26 * np.abs(np.sin(np.floor(p[:, 0] * 2.7) * 12.9 + np.floor(p[:, 1] * 4) * 7.3)))
    rafters = [cap((x, h - 0.05, s * d), (x, h + rise - 0.12, 0), 0.070) for x in np.linspace(-w + 0.2, w - 0.2, 5) for s in (-1, 1)] + [cap((-w - 0.15, h + rise - 0.02, 0), (w + 0.15, h + rise - 0.02, 0), 0.085)]
    m.add(U(*rafters), DWOOD, vox=0.034, tris=900, lo=lo, hi=hi)
    ch = both(_cobble(box((w * 0.58, h + rise * 0.75, d * 0.42), (0.34, 0.95, 0.34)), 0.22), F(lambda p: -p[:, 1] + h * 0.9))
    m.add(cut(ch, box((w * 0.58, h + rise + 0.6, d * 0.42), (0.17, 0.9, 0.17))), DSTONE, vox=0.036, tris=900, lo=lo, hi=hi)
    m.add(both(moss_on(outer.grow(0.05), h + rise * 0.9, 0.05, 1.6, seed), F(lambda p: bite.grow(0.2)(p) * -1)), WEED, vox=0.050, tris=1500, lo=lo, hi=hi, tone=tone(0.75, 1.1, h, h + rise))
    m.bake(reach=1.4, ground=0.0).save()


def quiet_house_a():
    _house("quiet_house_a", 2.6, 2.2, 3.0, 1.7, 3, [((2.4, 4.3, -1.2), 1.25), ((1.0, 4.6, -0.6), 0.8)])


def quiet_house_b():
    _house("quiet_house_b", 2.1, 2.5, 3.6, 2.1, 8, [((-1.9, 4.6, 1.4), 1.35)])


def quiet_lamp():
    """A street lamp still burning, somehow. Glass at y = 3.2."""
    m = Model("quiet_lamp")
    m.add(U(rev((0, 0, 0), [(0, 0), (0.26, 0), (0.26, 0.10), (0.16, 0.18), (0.13, 0.55), (0.075, 0.66), (0.060, 2.75), (0.10, 2.84), (0, 2.86)], 0.01), tor((0, 1.5, 0), 0.075, 0.022, "y"), cap((-0.30, 2.62, 0), (0.30, 2.62, 0), 0.026), ell((-0.31, 2.62, 0), 0.042), ell((0.31, 2.62, 0), 0.042)), IRON, vox=0.017, tris=900)
    cage = U(*[cap((x * 0.15, 2.88, z * 0.15), (x * 0.24, 3.36, z * 0.24), 0.018) for x in (-1, 1) for z in (-1, 1)], box((0, 2.88, 0), (0.17, 0.025, 0.17), 0.008), box((0, 3.38, 0), (0.27, 0.025, 0.27), 0.008))
    roof = both(F(lambda p: np.maximum(np.abs(p[:, 0]), np.abs(p[:, 2])) - 0.27 + (p[:, 1] - 3.40) * 0.85), F(lambda p: np.maximum(3.40 - p[:, 1], p[:, 1] - 3.68)))
    m.add(U(cage, roof, ell((0, 3.72, 0), 0.055)), IRON, vox=0.015, tris=1100)
    m.add(both(F(lambda p: np.maximum(np.abs(p[:, 0]), np.abs(p[:, 2])) - 0.125 - (p[:, 1] - 2.88) * 0.18), F(lambda p: np.maximum(2.92 - p[:, 1], p[:, 1] - 3.35))), GLOW, vox=0.018, tris=160)
    m.add(crust(cap((0, 0, 0), (0, 2.7, 0), 0.075), [(0.1, 0.5, 0.1, 1.0), (-0.1, 0.7, -0.05, 0.8), (0.05, 1.2, -0.1, 0.7)], 0.05), SHELL, vox=0.011, tris=420)
    m.bake(reach=0.3, ground=0.0).save()


def kirk_gate():
    """Two stone piers and an arch for the churchyard; the leaves are separate."""
    m = Model("kirk_gate")
    lo, hi = (-2.4, -0.05, -0.7), (2.4, 4.6, 0.7)
    piers = U(*[U(chunk((s * 1.75, 1.45, 0), (0.42, 1.50, 0.42), 11 + s), chunk((s * 1.75, 0.18, 0), (0.54, 0.20, 0.54), 14 + s), chunk((s * 1.75, 3.02, 0), (0.54, 0.14, 0.54), 17 + s)) for s in (-1, 1)])
    arch = both(tor((0, 2.95, 0), 1.72, 0.20, "z", squash=(1, 0.62)), above(3.0)).plus(lambda p: 0.02 * (np.abs(np.sin(np.arctan2(p[:, 0], p[:, 1] - 2.95) * 8)) < 0.16))
    m.add(U(_cobble(piers, 0.36, 0.018), arch), STONE, vox=0.034, tris=3000, lo=lo, hi=hi, tone=tone(0.70, 1.06, 0.0, 3.4))
    m.add(moss_on(U(piers, arch), 3.10, 0.035, 0.5, 1.0), WEED, vox=0.034, tris=900, lo=lo, hi=hi)
    m.bake(reach=0.5, ground=0.0).save()


def gate_leaf():
    """Wrought iron, 1.3 wide, hinged at x = 0."""
    m = Model("gate_leaf")
    bars = [cap((0.10 + k * 0.185, 0.12, 0), (0.10 + k * 0.185, 2.05 + 0.32 * math.sin(k / 6 * math.pi / 2), 0), 0.022) for k in range(7)]
    tips = [lock([(0.10 + k * 0.185, 2.05 + 0.32 * math.sin(k / 6 * math.pi / 2), 0), (0.10 + k * 0.185, 2.17 + 0.32 * math.sin(k / 6 * math.pi / 2), 0), (0.10 + k * 0.185, 2.32 + 0.32 * math.sin(k / 6 * math.pi / 2), 0)], [0.022, 0.050, 0.003], 0.5, (0, 0, 1), 7) for k in range(7)]
    m.add(U(*bars, *tips, *[cap((0.0, y, 0), (1.27, y, 0), 0.030) for y in (0.30, 1.05, 1.85)], tor((0.66, 1.45, 0), 0.26, 0.022, "z")), IRON, vox=0.015, tris=2200)
    m.bake(reach=0.2).save()


def gravestone():
    m = Model("gravestone")
    f = both(U(box((0, 0.42, 0), (0.34, 0.46, 0.085), 0.02), cyl((0, 0.86, 0), 0.34, 0.085, 0.02, "z")), above(-0.1))
    f = cut(f.rot((0, 0, 4)), U(tor((0.0, 0.86, -0.10), 0.15, 0.016, "z"), cap((0, 0.62, -0.10), (0, 1.10, -0.10), 0.016), cap((-0.18, 0.86, -0.10), (0.18, 0.86, -0.10), 0.016)))
    m.add(rough(f, 0.008, 14), STONE, vox=0.018, tris=1000, tone=tone(0.68, 1.06, 0, 1.1))
    m.add(moss_on(f, 1.10, 0.025, 0.24, 3.0), WEED, vox=0.020, tris=420)
    m.bake(reach=0.3, ground=0.0).save()


# ------------------------------------------------------------------ who lives there
def jelly():
    """A drifting lamp with opinions. Bell at the origin, arms below."""
    m = Model("jelly", {"dome": (None, (0, 0.1, 0)), "arms": ("dome", (0, -0.05, 0)), "ends": ("arms", (0, -0.65, 0))})
    dome = both(ell((0, 0, 0), (0.46, 0.40, 0.46)), above(-0.06)).plus(lambda p: -0.020 * np.abs(np.sin(np.arctan2(p[:, 0], p[:, 2]) * 8)) * sm(0.35, -0.05, p[:, 1]))
    m.add(cut(dome, ell((0, -0.10, 0), (0.40, 0.30, 0.40))), PAINT, "dome", 0.017, 1500, tone=tone(0.80, 1.20, -0.05, 0.4))
    m.add(U(*[ell((math.cos(a) * 0.13, 0.06, math.sin(a) * 0.13), (0.085, 0.10, 0.085)) for a in np.linspace(0, math.tau, 5)[:-1]], k=0.02), GLOW, "dome", 0.015, 420)
    m.add(U(*[ell((math.cos(a) * 0.445, -0.06, math.sin(a) * 0.445), 0.034) for a in np.linspace(0, math.tau, 17)[:-1]]), WHITE_, "dome", 0.012, 520)
    w = lambda p: (lambda t: {"ends": t, "arms": 1 - t})(sm(-0.35, -0.9, p[:, 1]))
    th = [lock([(math.cos(a) * 0.36, -0.06, math.sin(a) * 0.36), (math.cos(a + 0.2) * 0.34, -0.55, math.sin(a + 0.2) * 0.34), (math.cos(a - 0.1) * 0.40, -1.00, math.sin(a - 0.1) * 0.40), (math.cos(a + 0.15) * 0.33, -1.42, math.sin(a + 0.15) * 0.33)], [0.014, 0.012, 0.010, 0.003], n=20) for a in np.linspace(0, math.tau, 9)[:-1]]
    m.add(U(*th), WHITE_, w, 0.012, 900, tone=flat(0.95))
    fr = [lock([(math.cos(a) * 0.10, -0.02, math.sin(a) * 0.10), (math.cos(a + 0.7) * 0.15, -0.35, math.sin(a + 0.7) * 0.15), (math.cos(a) * 0.10, -0.70, math.sin(a) * 0.10), (math.cos(a + 0.5) * 0.12, -1.02, math.sin(a + 0.5) * 0.12)], [0.050, 0.075, 0.055, 0.006], 0.3, (math.cos(a), 0, math.sin(a)), 16) for a in np.linspace(0, math.tau, 5)[:-1]]
    m.add(U(*fr), CORAL, w, 0.015, 900)
    m.bake(reach=0.25).save()


def moray():
    """Two metres of temper. Head at -z; lies along z from the origin back."""
    J = {"s0": (None, (0, 0, 2.0))}
    prev = "s0"
    for k in range(1, 6):
        J["s%d" % k] = (prev, (0, 0, 2.0 - 0.38 * k))
        prev = "s%d" % k
    J["jaw"] = ("s5", (0, -0.05, -0.05))
    m = Model("moray", J)

    def w(p):
        t = np.clip((2.0 - p[:, 2]) / 0.38, 0, 5)
        return {"s%d" % k: np.clip(1 - np.abs(t - k), 0, 1) for k in range(6)}
    body = loft([(0, 0, 0)], 0) if False else lock([(0, 0, 2.05), (0, 0, 1.4), (0, 0.0, 0.7), (0, 0.01, 0.2), (0, 0.02, -0.15), (0, 0.0, -0.46), (0, -0.02, -0.66)], [0.19, 0.205, 0.20, 0.205, 0.225, 0.165, 0.080], n=40)
    tall = body.warp(lambda p: p * np.array((1.12, 0.88, 1.0)))
    mouth = F(lambda p: np.maximum(np.abs(p[:, 1] + 0.055 + 0.10 * (p[:, 2] + 0.15)) - 0.012 - 0.05 * sm(-0.2, -0.6, p[:, 2]), p[:, 2] + 0.16))
    up = both(cut(tall, mouth), F(lambda p: np.where(p[:, 2] < -0.12, -(p[:, 1] + 0.055), -1.0)))
    m.add(up, PAINT, w, 0.017, 2600, lo=(-0.4, -0.4, -0.8), hi=(0.4, 0.4, 2.2), tone=lambda p: 0.86 + 0.24 * (np.sin(p[:, 0] * 21 + p[:, 2] * 5) * np.sin(p[:, 1] * 24) * np.sin(p[:, 2] * 19) > 0.12))
    dn = both(cut(tall, mouth), F(lambda p: np.maximum(p[:, 1] + 0.055, p[:, 2] + 0.10)))
    m.add(dn, STRAW, "jaw", 0.015, 900)
    fin = both(F(lambda p: np.maximum(np.abs(p[:, 0]) - 0.012, tall(p) - 0.13 + 0.03 * np.abs(np.sin(p[:, 2] * 22)))), F(lambda p: np.maximum(0.05 - p[:, 1], -0.02 - p[:, 2] + 0.0)))
    m.add(fin, CORAL, w, 0.015, 1100, lo=(-0.1, 0.0, -0.1), hi=(0.1, 0.5, 2.2))
    tu, td = [], []
    for k in range(7):
        z = -0.24 - k * 0.062
        x = 0.125 * (1 - (k / 8) ** 2.2)
        tu += [lock([(s * x, -0.035, z), (s * x, -0.085, z - 0.012), (s * x * 0.95, -0.130, z + 0.008)], [0.016, 0.011, 0.002], n=5) for s in (-1, 1)]
        td += [lock([(s * x * 0.92, -0.110, z + 0.03), (s * x * 0.92, -0.065, z + 0.022), (s * x * 0.9, -0.030, z + 0.035)], [0.014, 0.010, 0.002], n=5) for s in (-1, 1)]
    m.add(U(*tu), WHITE_, "s5", 0.0075, 560)
    m.add(U(*td), WHITE_, "jaw", 0.0075, 560)
    m.add(ell((0.135, 0.085, -0.36), 0.050), GLOW, "s5", 0.009, 160, mirror=True)
    m.add(both(ell((0.140, 0.088, -0.362), 0.050), F(lambda p: np.hypot(p[:, 1] - 0.088, (p[:, 2] + 0.375) * 1.3) - 0.021)), INK, "s5", 0.006, 80, mirror=True)
    m.bake(reach=0.25).save()


def sexton():
    """The Sexton: a hermit crab that has outgrown everything except the church."""
    J = {"body": (None, (0, 0.52, 0)), "head": ("body", (0, 0.56, -0.34)), "belly": ("body", (0, 0.55, 0.30))}
    for s, n in ((1, "r"), (-1, "l")):
        J["eye_" + n] = ("head", (s * 0.13, 0.70, -0.46))
        J["claw_" + n] = ("body", (s * 0.42, 0.52, -0.30))
        J["pinch_" + n] = ("claw_" + n, (s * 0.66, 0.44, -0.74))
        J["thumb_" + n] = ("pinch_" + n, (s * 0.60, 0.46, -0.98))
        for k in range(3):
            J["leg%d_%s" % (k, n)] = ("body", (s * 0.40, 0.46, -0.10 + 0.20 * k))
            J["foot%d_%s" % (k, n)] = ("leg%d_%s" % (k, n), (s * (0.86 + 0.03 * k), 0.66, -0.20 + 0.34 * k))
    m = Model("sexton", J)
    trunk = U(ell((0, 0.52, -0.06), (0.46, 0.24, 0.42)), ell((0, 0.57, -0.32), (0.30, 0.20, 0.22)), k=0.10)
    plate = trunk.plus(lambda p: -0.012 * np.sin(p[:, 2] * 30 + np.abs(p[:, 0]) * 6))
    m.add(plate, RED, "body", 0.020, 2200, tone=tone(0.72, 1.12, 0.3, 0.75))
    m.add(both(trunk.grow(0.012), F(lambda p: p[:, 1] - 0.45)), STRAW, "body", 0.022, 700)
    # The soft part it would rather you never saw.
    bw = lambda p: (lambda t: {"belly": t, "body": 1 - t})(sm(0.15, 0.40, p[:, 2]))
    m.add(lock([(0, 0.54, 0.20), (0, 0.62, 0.52), (0.05, 0.78, 0.82), (0.16, 0.98, 0.98)], [0.24, 0.27, 0.20, 0.07], n=20).plus(lambda p: -0.018 * np.sin(p[:, 2] * 26 + p[:, 1] * 14)), CORAL, bw, 0.021, 1600, tone=tone(0.85, 1.15, 0.4, 1.0))
    # Face: stalked eyes, whiskers, busy mouthparts.
    for n, s in (("r", 1),):
        m.add(lock([(0.10, 0.66, -0.42), (0.13, 0.80, -0.50), (0.15, 0.94, -0.54)], [0.045, 0.036, 0.040], n=10), RED, "eye_r", 0.013, 320, mirror=True)
        m.add(ell((0.152, 1.00, -0.55), 0.078), GLOW, "eye_r", 0.012, 320, mirror=True)
        m.add(both(ell((0.152, 1.00, -0.558), 0.078), F(lambda p: np.hypot((p[:, 0] - 0.152) * 2.6, p[:, 1] - 1.0) - 0.052)), INK, "eye_r", 0.008, 120, mirror=True)
        m.add(both(ell((0.152, 1.00, -0.55), 0.090), F(lambda p: 1.022 + 0.35 * (p[:, 0] - 0.152) - p[:, 1])), RED, "eye_r", 0.011, 220, mirror=True, tone=flat(0.8))
    m.add(U(*[lock([(s * 0.05, 0.62, -0.52), (s * 0.16, 0.78, -0.78), (s * (0.34 + 0.1 * q), 0.86 - 0.2 * q, -1.05), (s * (0.62 + 0.1 * q), 0.70 - 0.3 * q, -1.18)], [0.016, 0.012, 0.008, 0.002], n=20) for s in (-1, 1) for q in (0, 1)]), RED, "head", 0.011, 760, tone=flat(1.2))
    m.add(U(*[lock([(s * x, 0.50, -0.50), (s * (x + 0.03), 0.42, -0.58), (s * (x - 0.02), 0.33, -0.56)], [0.040, 0.034, 0.008], n=8) for s in (-1, 1) for x in (0.05, 0.12, 0.19)]), STRAW, "head", 0.013, 620)

    # Claws: one for work, one for show.
    def claw(sd, big):
        s = sd
        n = "r" if s > 0 else "l"
        g = big
        arm = U(ell((s * 0.44, 0.52, -0.32), (0.13, 0.12, 0.13)), cap((s * 0.44, 0.52, -0.32), (s * 0.70, 0.60, -0.54), 0.095, 0.100), cap((s * 0.70, 0.60, -0.54), (s * 0.66, 0.46, -0.74), 0.100, 0.090), k=0.03)
        m.add(rough(arm, 0.012, 30), RED, "claw_" + n, 0.017, 1100, tone=tone(0.78, 1.10, 0.35, 0.7))
        palm = ell((s * 0.60, 0.44, -0.92), (0.17 * g, 0.20 * g, 0.24 * g))
        top = lock([(s * 0.60, 0.44 + 0.12 * g, -1.00), (s * (0.60 - 0.03 * g), 0.44 + 0.15 * g, -1.00 - 0.22 * g), (s * (0.60 - 0.06 * g), 0.44 + 0.02 * g, -1.00 - 0.40 * g)], [0.11 * g, 0.085 * g, 0.012], n=14)
        bot = lock([(s * 0.60, 0.44 - 0.07 * g, -1.02), (s * (0.60 - 0.02 * g), 0.44 - 0.12 * g, -1.02 - 0.20 * g), (s * (0.60 - 0.06 * g), 0.44 - 0.01 * g, -1.02 - 0.37 * g)], [0.10 * g, 0.070 * g, 0.012], n=14)
        bumps = U(*[ell(tuple(snap(palm, np.array([[s * (0.60 + 0.2 * math.cos(a) * g), 0.44 + 0.2 * math.sin(a) * g, -0.92 + 0.15 * z]]), 0.3, 8)[0]), 0.022 * g) for a in np.linspace(0, math.tau, 10)[:-1] for z in (-0.6, 0.2, 0.9)])
        m.add(U(palm, bot, bumps, k=0.012), RED, "pinch_" + n, 0.017, 1700, tone=tone(0.78, 1.14, 0.2, 0.65))
        m.add(top, RED, "thumb_" + n, 0.015, 620, tone=flat(1.08))
        tt = [ell((s * (0.60 - 0.02 * g), 0.44 + (0.045 if q else -0.035) * g, -1.04 - k * 0.065 * g), 0.022 * g) for k in range(5) for q in (0,)]
        m.add(U(*tt), WHITE_, "pinch_" + n, 0.010, 320)
    claw(1, 1.35)
    claw(-1, 0.95)
    for k in range(3):
        a = (0.40, 0.46, -0.10 + 0.20 * k)
        b = (0.86 + 0.03 * k, 0.66 - 0.03 * k, -0.20 + 0.34 * k)
        c = (1.10 + 0.02 * k, 0.24, -0.26 + 0.42 * k)
        e = (1.16 + 0.02 * k, 0.0, -0.28 + 0.44 * k)
        m.add(U(cap(a, b, 0.085, 0.070), ell(b, 0.076)), RED, "leg%d_r" % k, 0.015, 520, mirror=True, tone=tone(0.8, 1.1, 0.4, 0.7))
        m.add(lock([b, tuple((np.array(b) + np.array(c)) * 0.5 + (0.03, 0.03, 0)), c, e], [0.070, 0.060, 0.045, 0.008], n=14), RED, "foot%d_r" % k, 0.015, 520, mirror=True, tone=tone(0.62, 1.1, 0.0, 0.6))
    m.bake(reach=0.35, ground=0.0).save()


def steeple():
    """The top half of St Orlo's, worn on the Sexton's back. Mouth of the 'shell' at the front, base y = 0."""
    m = Model("steeple")
    lo, hi = (-0.80, -0.12, -0.80), (0.80, 2.75, 0.85)
    sq = lambda h, y0, y1: F(lambda p: np.maximum(np.maximum(np.abs(p[:, 0]), np.abs(p[:, 2])) - h, np.maximum(y0 - p[:, 1], p[:, 1] - y1)))
    base = sq(0.46, -0.06, 0.78)
    belfry = sq(0.39, 0.78, 1.34)
    holes = U(*[U(box((0, 1.00, 0), (a, 0.17, b)), cyl((0, 1.17, 0), 0.17, 0.6, 0.0, "z" if b > a else "x")) for a, b in ((0.17, 0.6), (0.6, 0.17))])
    mouth = ell((0, 0.10, -0.42), (0.36, 0.34, 0.42))
    walls = cut(cut(cut(_cobble(U(base, belfry), 0.105, 0.009), holes), sq(0.29, 0.86, 1.30)), mouth, 0.02)
    broken = F(lambda p: p[:, 1] - (0.02 + 0.10 * np.sin(np.arctan2(p[:, 0], p[:, 2]) * 5) + 0.05 * np.sin(np.arctan2(p[:, 0], p[:, 2]) * 13)))
    m.add(cut(walls, F(lambda p: broken(p))), STONE, vox=0.020, tris=6000, lo=lo, hi=hi, tone=lambda p: 0.74 + 0.26 * sm(0, 1.2, p[:, 1]) + 0.05 * np.sin(np.floor(p[:, 1] / 0.105) * 9))
    trims = U(*[sq(h, y - 0.030, y + 0.030) for h, y in ((0.50, 0.78), (0.44, 1.36))], *[both(box((x * 0.43, 0.38, z * 0.43), (0.085, 0.46, 0.085), 0.01), above(-0.04)) for x in (-1, 1) for z in (-1, 1)])
    m.add(cut(trims, mouth), WHITE_, vox=0.017, tris=1800, lo=lo, hi=hi, tone=flat(0.78))
    spire = both(F(lambda p: (np.maximum(np.maximum(np.abs(p[:, 0]), np.abs(p[:, 2])), (np.abs(p[:, 0]) + np.abs(p[:, 2])) * 0.72) - 0.40 * (1 - (p[:, 1] - 1.38) / 1.16)) * 0.92), F(lambda p: np.maximum(1.38 - p[:, 1], p[:, 1] - 2.50)))
    row = spire.plus(lambda p: -0.014 * (1 - (p[:, 1] * 11 - np.floor(p[:, 1] * 11))) - 0.004 * np.sign(np.sin((p[:, 0] + p[:, 2]) * 48 + np.floor(p[:, 1] * 11) * 3.1)))
    m.add(cut(row, ell((0.34, 1.86, -0.22), (0.17, 0.16, 0.2))), PAINT, vox=0.017, tris=4200, lo=lo, hi=hi, tone=lambda p: 0.78 + 0.24 * np.abs(np.sin(np.floor(p[:, 1] * 11) * 5.3 + np.floor(np.arctan2(p[:, 0], p[:, 2]) * 6) * 2.7)))
    m.add(U(cap((0, 2.44, 0), (0.03, 2.70, 0), 0.016), cap((-0.07, 2.60, 0), (0.12, 2.61, 0), 0.012), ell((0, 2.47, 0), 0.040)), BRASS_, vox=0.011, tris=320, lo=lo, hi=hi)
    # A clock stopped at ten past four, and the bell it's been missing.
    m.add(cyl((0, 0.56, -0.465), 0.165, 0.020, 0.006, "z"), WHITE_, vox=0.012, tris=420, lo=lo, hi=hi)
    m.add(U(tor((0, 0.56, -0.480), 0.170, 0.020, "z"), cap((0, 0.56, -0.492), (0.078, 0.518, -0.492), 0.011), cap((0, 0.56, -0.492), (0.105, 0.62, -0.492), 0.008)), IRON, vox=0.009, tris=560, lo=lo, hi=hi)
    m.add(rev((0, 0.92, 0), [(0, 0.30), (0.07, 0.29), (0.11, 0.24), (0.135, 0.10), (0.185, 0.02), (0.175, 0.0), (0.12, 0.09), (0.09, 0.22), (0, 0.26)], 0.003), BRASS_, vox=0.011, tris=700, lo=lo, hi=hi)
    m.add(both(moss_on(U(base, belfry, spire), 1.62, 0.020, 1.0, 1.5), F(lambda p: -mouth.grow(0.03)(p))), WEED, vox=0.020, tris=1600, lo=lo, hi=hi)
    m.add(crust(U(base, belfry), [(0.5, 0.25, 0.1, 1.3), (0.5, 0.4, -0.2, 0.9), (-0.5, 0.30, 0.2, 1.2), (-0.5, 0.62, -0.1, 0.8), (0.2, 0.3, 0.5, 1.4), (-0.2, 0.5, 0.5, 1.0), (0.42, 1.1, 0.25, 0.8)], 0.050), SHELL, vox=0.012, tris=1100, lo=lo, hi=hi)
    m.bake(reach=0.4).save()


CAST = (dive_bell, bell_post, chapel_bell, kelp_a, kelp_b, coral_tube, clam, clam_lid, quiet_house_a, quiet_house_b, quiet_lamp, kirk_gate, gate_leaf, gravestone, jelly, moray, sexton, steeple)

if __name__ == "__main__":
    bpy.ops.wm.read_factory_settings(use_empty=True)
    if "--only" in sys.argv:
        for name in sys.argv[sys.argv.index("--only") + 1].split(","):
            globals()[name]()
    else:
        for f in CAST:
            f()
    print("QUIET DONE")
