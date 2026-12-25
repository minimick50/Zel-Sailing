# Things to look at on the two plainest isles: the lens-grinder's garden on Lenswick (lw_*)
# and whatever lives on Wolf Skerry (ws_*). See sdfkit.py. Scenery slots: 0 stone, 1 dark
# stone, 2 copper, 3 timber, 4 dark timber, 5 glow, 8 brass, 9 glass, 10 dark, 15 pale.
import os
import sys

sys.path.append(os.path.dirname(os.path.abspath(__file__)))
from make_people import *
from make_beasts import flat, tone, chunk, moss_on
from make_nature import cushion, weather
from sdfkit import _n

ST, DST, COP, TIM, DTIM, GLOW, BRS, GLASS, DRK, PALE = 0, 1, 2, 3, 4, 5, 8, 9, 10, 15


def lw_armillary():
    """The heavens in brass, taller than you are, on a stone foot. North is -z."""
    m = Model("lw_armillary")
    A = dict(lo=(-1.7, -0.2, -1.7), hi=(1.7, 4.0, 1.7))
    m.add(rev((0, 0, 0), [(0, -0.1), (1.10, -0.1), (1.12, 0.16), (0.92, 0.20), (0.90, 0.42), (0.50, 0.50), (0.38, 0.72), (0.40, 1.00), (0.55, 1.08), (0.56, 1.20), (0, 1.22)], 0.02), ST, None, 0.045, 1500, tone=tone(0.85, 1.08, 0, 1.2), **A)
    m.add(rev((0, 0, 0), [(0, 0.23), (0.95, 0.23), (0.95, 0.36), (0, 0.36)], 0.0), DST, None, 0.050, 420, tone=flat(0.8), **A)
    y = 2.42
    c = (0, y, 0)
    # A cradle, two great rings that stand still, and three that used to turn.
    m.add(U(cap((0, 1.18, 0), (0, 1.32, 0), 0.10), *[lock([(0, 1.28, 0), (math.sin(a) * 0.62, 1.42, math.cos(a) * 0.62), (math.sin(a) * 1.10, 1.92, math.cos(a) * 1.10), (math.sin(a) * 1.20, y, math.cos(a) * 1.20)], [0.075, 0.060, 0.050, 0.055], n=26) for a in np.radians((45, 135, 225, 315))]), COP, None, 0.034, 2400, tone=flat(0.85), **A)
    m.add(U(tor(c, 1.20, 0.060), tor(c, 1.12, 0.046, "x")), BRS, None, 0.030, 2600, **A)
    m.add(U(both(cyl((0, 0, 0), 1.03, 0.12), F(lambda p: 0.975 - np.hypot(p[:, 0], p[:, 2]))).rot((23, 0, 12)).move(c), tor((0, 0, 0), 0.88, 0.038).rot((-34, 30, 0)).move(c)), BRS, None, 0.028, 2600, tone=flat(1.08), **A)
    d = _n(np.array((0.16, 0.90, -0.40)))
    o = np.array(c)
    m.add(U(cap(tuple(o - d * 1.42), tuple(o + d * 1.42), 0.034), ell(tuple(o + d * 1.46), 0.085), ell(tuple(o - d * 1.46), 0.065)), COP, None, 0.028, 520, **A)
    m.add(ell(c, 0.27), GLOW, None, 0.045, 320, tone=flat(1.0), **A)
    for r, a, h, s in ((0.52, 40, 0.10, 0.085), (0.70, 170, -0.16, 0.115), (0.86, 285, 0.06, 0.070)):
        q = (math.sin(math.radians(a)) * r, y + h, math.cos(math.radians(a)) * r)
        m.add(ell(q, s), [COP, PALE, GLASS][int(r * 10) % 3], None, 0.030, 160, **A)
        m.add(cap(c, q, 0.014), BRS, None, 0.022, 90, **A)
    m.bake(reach=0.8, ground=0.0).save()


def lw_telescope():
    """On three legs, looking up over -z."""
    m = Model("lw_telescope")
    hub = np.array((0, 1.18, 0))
    m.add(U(*[cap((math.sin(a) * 0.62, 0.02, math.cos(a) * 0.62), (math.sin(a) * 0.07, 1.12, math.cos(a) * 0.07), 0.036, 0.030) for a in np.radians((20, 140, 260))]), TIM, None, 0.018, 620)
    m.add(U(ell(tuple(hub), (0.13, 0.11, 0.13)), *[ell((math.sin(a) * 0.62, 0.03, math.cos(a) * 0.62), (0.055, 0.035, 0.055)) for a in np.radians((20, 140, 260))], tor((0, 0.52, 0), 0.36, 0.014)), COP, None, 0.016, 620)
    d = _n(np.array((0, 0.60, -0.80)))
    o = hub + np.array((0, 0.13, 0))
    for a, b, r in ((-0.62, 0.10, 0.075), (0.05, 0.62, 0.100), (0.58, 1.10, 0.128)):
        m.add(cap(tuple(o + d * a), tuple(o + d * b), r), BRS, None, 0.018, 420, tone=flat(0.95 + r))
    for a, r in ((-0.60, 0.092), (0.08, 0.118), (0.60, 0.146), (1.08, 0.150)):
        m.add(cyl((0, 0, 0), r, 0.035, 0.01, "z").rot((36.9, 0, 0)).move(tuple(o + d * a)), COP, None, 0.014, 220, tone=flat(0.8))
    m.add(ell((0, 0, 0), (0.118, 0.118, 0.030)).rot((36.9, 0, 0)).move(tuple(o + d * 1.21)), GLASS, None, 0.016, 200)
    m.bake(reach=0.4, ground=0.0).save()


def lw_shard():
    """One that broke: a lens as wide as a cart, gone into the ground on its edge."""
    m = Model("lw_shard")
    A = dict(lo=(-2.0, -0.4, -1.4), hi=(2.0, 2.8, 1.4))
    lens = both(ell((0, 0, -1.62), (2.6, 2.6, 1.86)), ell((0, 0, 1.62), (2.6, 2.6, 1.86))).rot((16, 0, 0)).move((0, 0.75, 0))
    jag = F(lambda p: 0.80 * p[:, 0] + 0.55 * p[:, 1] - 1.42 + 0.16 * np.sin(p[:, 1] * 3.1 + 0.6) + 0.10 * np.abs(((p[:, 1] * 1.4 + p[:, 2]) % 1) - 0.5))
    crack = both(F(lambda p: np.abs(p[:, 0] * 0.9 - (p[:, 1] - 1.1) * 0.55 + 0.10 * np.sin(p[:, 1] * 6)) - 0.018), above(0.7))
    m.add(both(cut(both(lens, jag), crack, 0.01), above(-0.25)), GLASS, None, 0.050, 1500, tone=lambda p: 0.86 + 0.26 * sm(0, 2.4, p[:, 1]), **A)
    ring = both(tor((0, 0, 0), 1.60, 0.115, "z").rot((16, 0, 0)).move((0, 0.75, 0)), F(lambda p: 0.80 * p[:, 0] + 0.55 * p[:, 1] - 1.10))
    m.add(both(ring, above(-0.25)), BRS, None, 0.045, 900, tone=flat(0.85), **A)
    g = np.random.default_rng(4)
    bits = [box((1.05 + 0.42 * g.random() - 0.2, 0.05, -0.55 + 1.2 * g.random()), (0.16 * g.random() + 0.06, 0.035, 0.12), 0.01, (12 * g.normal(), 360 * g.random(), 14 * g.normal())) for _ in range(7)]
    m.add(U(*bits), GLASS, None, 0.030, 420, tone=flat(1.05), **A)
    mound = ell((-0.1, -0.12, 0), (1.75, 0.30, 0.85)).plus(lambda p: 0.05 * np.sin(p[:, 0] * 5) * np.cos(p[:, 2] * 6))
    m.add(both(mound, above(-0.25)), DST, None, 0.070, 420, tone=flat(1.0), **A)
    m.bake(reach=0.6, ground=0.0).save()


def lw_paving():
    """A round of flagstones with the sky set into it, 3.3 across the middle to the edge."""
    m = Model("lw_paving")
    A = dict(lo=(-3.6, -0.2, -3.6), hi=(3.6, 0.3, 3.6))
    g = np.random.default_rng(8)
    st = []
    for R, n, half in ((2.86, 20, 0.40), (1.98, 14, 0.40), (1.12, 8, 0.40)):
        for i in range(n):
            a = (i + 0.5 * (n == 14)) * 2 * math.pi / n
            wide = math.pi * R / n - 0.035
            st.append(box((math.sin(a) * R, 0.0 + 0.012 * g.normal(), math.cos(a) * R), (wide, 0.075, half), 0.03, (0.8 * g.normal(), math.degrees(a), 0.8 * g.normal())))
    st.append(cyl((0, 0.0, 0), 0.66, 0.075, 0.03))
    m.add(U(*st), ST, None, 0.050, 4200, tone=clumps(st, 0.15, 7, 0.98), **A)
    m.add(cyl((0, -0.045, 0), 3.22, 0.06), DST, None, 0.10, 420, tone=flat(0.7), **A)
    star = []
    for k in range(16):
        a = k * math.pi / 8
        r = (1.72, 0.62, 1.12, 0.62)[k % 4]
        star.append((math.sin(a) * r, math.cos(a) * r))
    m.add(ext((0, 0.072, 0), star, 0.022, 0.0, "y"), BRS, None, 0.032, 900, tone=flat(1.0), **A)
    m.add(ext((0, 0.082, 0), [(x * 0.55, z * 0.55) for x, z in star], 0.024, 0.0, "y"), COP, None, 0.030, 700, tone=flat(0.85), **A)
    # Somebody's constellation, in bits of glass, with the lines between.
    pts = [(-2.55, 1.10), (-1.95, 1.75), (-1.10, 2.15), (-0.25, 2.60), (0.75, 2.30), (1.05, 2.95), (1.75, 1.95)]
    P = [np.array((x, 0.078, z)) for x, z in pts]
    m.add(U(*[cap(tuple(P[i]), tuple(P[j]), 0.020) for i, j in ((0, 1), (1, 2), (2, 3), (3, 4), (4, 5), (4, 6))]), BRS, None, 0.022, 700, **A)
    m.add(U(*[ell(tuple(q), (0.095, 0.045, 0.095)) for q in P], ell((0, 0.10, 0), (0.17, 0.06, 0.17))), GLOW, None, 0.024, 700, tone=flat(1.0), **A)
    m.bake(reach=0.4).save()


def ws_den():
    """Slabs that fell together and left a hole. The hole's on -z."""
    m = Model("ws_den")
    A = dict(lo=(-3.6, -0.4, -2.8), hi=(3.6, 3.8, 2.8))
    st = [chunk((-1.95, 0.85, -0.2), (0.95, 1.25, 1.75), 3, 0.20, 0.12).rot((0, 0, 0)), chunk((1.90, 0.75, 0.0), (0.92, 1.10, 1.60), 5, 0.20, 0.12),
          chunk((0.05, 0.9, 1.45), (1.75, 1.35, 0.95), 8, 0.22, 0.12), chunk((-0.15, 2.18, -0.15), (2.45, 0.42, 1.85), 11, 0.16, 0.10).rot((0, 0, 0)),
          chunk((0.65, 2.82, 0.55), (1.35, 0.42, 1.10), 14, 0.16, 0.10), chunk((-2.75, 0.30, -1.35), (0.55, 0.45, 0.50), 17, 0.14, 0.08), chunk((2.55, 0.28, -1.30), (0.50, 0.40, 0.55), 19, 0.14, 0.08)]
    hole = ell((0, 0.62, -1.2), (1.02, 1.10, 2.1))
    pile = U(*st, k=0.05)
    old, bed, r = weather(lambda p: pile(p), 77, 8, 5, 20, 2.0, 0.013, (0.03, 0.14), 0.75)
    shade_ = r.uniform(0.92, 1.07, 9)
    each = clumps(st, 0.16, 4, 0.95, tone(0.80, 1.10, 0, 3))
    whole = both(cut(old, hole, 0.06), above(-0.3))
    m.add(whole, ST, None, 0.052, 11500, crease=28, tone=lambda p: each(p) * shade_[bed(p)[1]], **A)
    m.add(both(both(ell((0, 0.62, -0.75), (1.10, 1.18, 1.72)), F(lambda p: -p[:, 2] - 1.15)), above(-0.2)), DRK, None, 0.09, 500, tone=flat(0.6), **A)
    # Snow lying on whatever's flat enough, deeper on top.
    cushion(m, both(cut(pile, hole.grow(0.05), 0.06), above(-0.3)), PALE, 31, 0.060, 5200, 0.105, 0.55, 1.7, tone=lambda p: 0.93 + 0.09 * sm(1.5, 3.4, p[:, 1]), **A)
    # Icicles along the lip.
    m.add(U(*[cap((x, 1.86 - 0.10 * abs(x), -1.86 + 0.12 * abs(x)), (x, 1.86 - 0.10 * abs(x) - h, -1.86 + 0.12 * abs(x)), 0.055, 0.008) for x, h in ((-0.95, 0.34), (-0.62, 0.52), (-0.28, 0.30), (0.12, 0.44), (0.48, 0.62), (0.86, 0.36))]), GLASS, None, 0.024, 700, **A)
    m.bake(reach=1.0, ground=0.0).save()


def ws_stone():
    """A standing stone with the moon cut into it, and something else's claws. Its face is -z."""
    m = Model("ws_stone")
    A = dict(lo=(-1.3, -0.3, -1.0), hi=(1.3, 4.2, 1.0))
    body = box((0, 1.75, 0), (0.62, 1.95, 0.34), 0.16, (0, 0, 3)).plus(lambda p: 0.045 * np.sin(p[:, 1] * 3.3 + p[:, 0] * 4) + 0.03 * np.sin(p[:, 1] * 8 + p[:, 2] * 7) + 0.10 * sm(1.6, 3.8, p[:, 1]) * np.abs(p[:, 0]))
    moon = cut(cyl((0.02, 2.78, -0.34), 0.33, 0.13, 0.0, "z"), cyl((0.15, 2.86, -0.34), 0.27, 0.3, 0.0, "z"))
    claws = U(*[cap((x - 0.10, 2.02, -0.345), (x + 0.16, 1.05, -0.335), 0.060, 0.022) for x in (-0.28, -0.08, 0.12, 0.32)])
    m.add(both(cut(cut(body, moon, 0.01), claws, 0.02), above(-0.25)), ST, None, 0.042, 2400, tone=tone(0.80, 1.10, 0, 3.6), **A)
    m.add(both(moon.grow(-0.02), F(lambda p: -p[:, 2] - 0.355)), GLOW, None, 0.026, 320, tone=flat(1.0), **A)
    m.add(U(ell((0.12, 3.68, 0), (0.52, 0.12, 0.36)), ell((0.0, 0.06, -0.05), (1.02, 0.16, 0.74))).plus(lambda p: 0.02 * np.sin(p[:, 0] * 7 + p[:, 2] * 5)), PALE, None, 0.045, 700, **A)
    kerb = [chunk((math.sin(a) * 0.95, 0.10, math.cos(a) * 0.68), (0.20, 0.17, 0.17), 30 + i, 0.06, 0.04) for i, a in enumerate(np.arange(7) * 2 * math.pi / 7 + 0.4)]
    m.add(U(*kerb), DST, None, 0.040, 900, tone=clumps(kerb, 0.14, 2, 0.95), **A)
    m.bake(reach=0.7, ground=0.0).save()


def ws_bones():
    """Somebody large, some time ago. Head towards -z."""
    m = Model("ws_bones")
    A = dict(lo=(-1.4, -0.3, -2.6), hi=(1.4, 1.6, 1.8))
    ribs = []
    for i in range(6):
        z = -0.75 + i * 0.38
        s = (0.80, 1.0, 1.06, 1.0, 0.86, 0.66)[i]
        for q in (-1, 1):
            if (i, q) == (3, 1):
                continue
            ribs.append(lock([(0, 0.92 * s + 0.04, z), (q * 0.42 * s, 0.98 * s, z + 0.04), (q * 0.74 * s, 0.62 * s, z + 0.10), (q * 0.66 * s, 0.10, z + 0.16), (q * 0.50 * s, -0.12, z + 0.18)], [0.055, 0.058, 0.052, 0.044, 0.034], n=22))
    spine = [ell((0, 0.94 - 0.030 * abs(i - 4) ** 1.3, -1.05 + i * 0.29), (0.085, 0.10, 0.12)) for i in range(11)]
    m.add(U(*ribs, *spine), PALE, None, 0.030, 3400, tone=lambda p: 0.82 + 0.20 * sm(0, 1.0, p[:, 1]), **A)
    skull = U(ell((0, 0.34, -1.72), (0.30, 0.28, 0.36)), ell((0, 0.24, -2.12), (0.17, 0.15, 0.34)), k=0.12)
    eyes = U(ell((0.17, 0.40, -1.92), (0.085, 0.080, 0.12)), ell((-0.17, 0.40, -1.92), (0.085, 0.080, 0.12)), ell((0, 0.30, -2.44), (0.06, 0.05, 0.08)))
    m.add(cut(skull, eyes, 0.02), PALE, None, 0.026, 1100, **A)
    m.add(U(*[cap((x, 0.13, z), (x * 1.02, 0.02, z - 0.01), 0.026, 0.008) for x in (-0.13, 0.13) for z in (-2.36, -2.22, -2.08)], *[lock([(q * 0.20, 0.56, -1.60), (q * 0.42, 0.78, -1.52), (q * 0.46, 1.06, -1.62)], [0.060, 0.045, 0.012], n=12) for q in (-1, 1)]), PALE, None, 0.018, 620, tone=flat(1.05), **A)
    m.add(ell((0, 0.36, -1.80), (0.20, 0.17, 0.24)), DRK, None, 0.050, 160, tone=flat(0.7), **A)
    m.bake(reach=0.5, ground=0.0).save()


CAST = (lw_armillary, lw_telescope, lw_shard, lw_paving, ws_den, ws_stone, ws_bones)

if __name__ == "__main__":
    bpy.ops.wm.read_factory_settings(use_empty=True)
    for name in sys.argv[sys.argv.index("--only") + 1].split(",") if "--only" in sys.argv else [f.__name__ for f in CAST]:
        globals()[name]()
    print("POLISH DONE")
