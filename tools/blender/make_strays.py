# Three foes that each want fighting differently: a Spinejack (an urchin with feet and a
# short temper), a Burrowmaw (swims through sand, snow or ash) and a Hushlight (a lamp
# that got tired of being carried). Facing -z, feet on y = 0. Slots are Beasts'.
import os
import sys

sys.path.append(os.path.dirname(os.path.abspath(__file__)))
from sdfkit import *
from sdfkit import _n

HIDE, BELLY, DARKER, BONE, ACC, EYE, PUPIL, WOOD, GOLD, ACC2, DARK, IRON, WHITE = 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 15


def sm(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def tone(lo, hi, y0, y1):
    return lambda p: lo + (hi - lo) * sm(y0, y1, p[:, 1])


def flat(v):
    return lambda p: v + 0 * p[:, 0]


def around(n, seed=0.0):
    """n directions spread evenly over a ball."""
    out = []
    for k in range(n):
        y = 1 - 2 * (k + 0.5) / n
        a = k * 2.39996 + seed
        r = math.sqrt(1 - y * y)
        out.append(np.array([math.sin(a) * r, y, math.cos(a) * r]))
    return out


def spinejack():
    c = np.array((0, 0.40, 0))
    m = Model("spinejack", {"body": (None, tuple(c)), "spines": ("body", tuple(c)), "foot_r": (None, (0.13, 0.12, 0)), "foot_l": (None, (-0.13, 0.12, 0)), "lid_r": ("body", (0.105, 0.50, -0.22)), "lid_l": ("body", (-0.105, 0.50, -0.22))})
    ball = ell(tuple(c), (0.300, 0.285, 0.295)).plus(lambda p: -0.010 * np.abs(np.sin(np.arctan2(p[:, 0], p[:, 1] - c[1]) * 5)))
    m.add(ball, HIDE, "body", 0.0110, 1500, tone=tone(0.70, 1.10, 0.12, 0.66))
    # A bald patch for a face.
    face = both(ell(tuple(c), (0.312, 0.297, 0.307)), ell((0, 0.41, -0.30), (0.205, 0.175, 0.20)), k=0.02)
    m.add(face, BELLY, "body", 0.0100, 760, tone=tone(0.88, 1.08, 0.25, 0.6))
    m.add(ell((0.105, 0.465, -0.268), (0.068, 0.078, 0.046)).sym(), WHITE, "body", 0.0078, 420)
    m.add(ell((0.093, 0.455, -0.306), (0.027, 0.036, 0.016)).sym(), PUPIL, "body", 0.0055, 200)
    m.add(both(ell((0.105, 0.470, -0.262), (0.080, 0.090, 0.060)), above(0.495, (0.55, 0)), k=0.006), DARKER, "lid_r", 0.0078, 300, mirror=True)
    m.add(lock([(-0.085, 0.330, -0.272), (-0.03, 0.305, -0.300), (0.03, 0.305, -0.300), (0.085, 0.330, -0.272)], [0.006, 0.013, 0.013, 0.006], n=12), DARK, "body", 0.0058, 240)
    m.add(U(*[cap((x, 0.314, -0.296), (x * 1.05, 0.342, -0.305), 0.0125, 0.003) for x in (-0.045, 0.045)]), WHITE, "body", 0.0050, 120)
    sp, tips = [], []
    for k, d in enumerate(around(74, 0.4)):
        if d[2] < -0.50 and abs(d[0]) < 0.72 and d[1] > -0.62 and d[1] < 0.66:
            continue
        if d[1] < -0.72:
            continue
        L = 0.235 + 0.075 * ((k * 0.618) % 1)
        a = c + d * 0.255
        b = c + d * (0.29 + L)
        sp.append(cap(tuple(a), tuple(b), 0.0300, 0.0035))
        tips.append(cap(tuple(c + d * (0.29 + L * 0.60)), tuple(b), 0.0158, 0.0040))
    m.add(U(*sp), DARKER, "spines", 0.0095, 2800, tone=lambda p: 0.82 + 0.5 * sm(0.30, 0.55, np.linalg.norm(p - c, axis=1)))
    m.add(U(*tips), BONE, "spines", 0.0070, 1300)
    m.add(U(cap((0.13, 0.17, 0), (0.135, 0.06, -0.01), 0.050, 0.044), ell((0.140, 0.045, -0.055), (0.072, 0.045, 0.105)), *[ell((0.140 + x, 0.032, -0.150), (0.026, 0.026, 0.036)) for x in (-0.042, 0, 0.042)], k=0.022), ACC, "foot_r", 0.0092, 420, mirror=True, tone=tone(0.80, 1.05, 0.0, 0.16))
    m.bake(reach=0.22, ground=0.0).save()


def burrowmaw():
    """What comes up. Three jaws that open like a bad flower."""
    J = {"base": (None, (0, 0.10, 0.10)), "mid": ("base", (0, 0.62, 0.08)), "head": ("mid", (0, 1.16, 0.0))}
    hub = np.array((0, 1.36, -0.10))
    ang = (90, 210, 330)
    for n, a in zip("abc", ang):
        J["jaw_" + n] = ("head", tuple(hub + 0.17 * np.array((math.cos(math.radians(a)), math.sin(math.radians(a)) * 0.9, 0.0)) + np.array((0, 0.0, 0.0))))
    for s, x in (("r", 1), ("l", -1)):
        J["claw_" + s] = ("base", (0.34 * x, 0.26, -0.10))
    m = Model("burrowmaw", J)
    # A thick, ringed trunk leaning forward at the top.
    path_ = [(0, -0.35, 0.16), (0, 0.10, 0.14), (0, 0.55, 0.10), (0, 0.95, 0.04), (0, 1.22, -0.04)]
    trunk = lock(path_, [0.36, 0.345, 0.300, 0.265, 0.245], n=30)
    rings = trunk.plus(lambda p: -0.018 * np.sin(p[:, 1] * 31 + p[:, 2] * 7))

    def bone_(p):
        y = p[:, 1]
        a = sm(0.42, 0.78, y)
        b = sm(1.00, 1.26, y)
        return {"base": 1 - a, "mid": a * (1 - b), "head": a * b}
    m.add(rings, HIDE, bone_, 0.0150, 2600, tone=lambda p: 0.74 + 0.30 * sm(0.0, 1.2, p[:, 1]))
    belly = both(rings.grow(0.007), F(lambda p: p[:, 2] + 0.10 - 0.05 * p[:, 1]), k=0.02)
    m.add(belly, BELLY, bone_, 0.0140, 1500, tone=lambda p: 0.90 + 0.16 * np.sin(p[:, 1] * 31 + p[:, 2] * 7))
    pl = []
    for k in range(6):
        y = 0.16 + k * 0.20
        z = float(np.interp(y, (0.10, 0.55, 0.95, 1.22), (0.14, 0.10, 0.04, -0.04)) + np.interp(y, (0.10, 0.55, 0.95, 1.22), (0.345, 0.300, 0.265, 0.245)))
        w = 1.0 - 0.06 * k
        pl.append(ell((0, y + 0.02, z - 0.015), (0.200 * w, 0.150, 0.062), (-20, 0, 0)))
        pl.append(cap((0, y + 0.10, z + 0.015), (0, y + 0.175, z + 0.115), 0.052 * w, 0.010))
    m.add(U(*pl, k=0.02), DARKER, bone_, 0.0125, 1700, tone=lambda p: 0.82 + 0.35 * sm(-0.2, 0.9, np.sin((p[:, 1] - 0.16) * 31.4)))
    # The jaws: a closed bud split three ways, hinged round the throat, toothed along the splits.
    mid = hub + np.array((0, 0, -0.16))
    bud = lambda k: ell(tuple(mid), (0.262 - k, 0.262 - k, 0.440 - k * 1.3))
    for n, a in zip("abc", ang):
        up = np.array((math.cos(math.radians(a)), math.sin(math.radians(a)), 0.0))
        side = np.array((-up[1], up[0], 0.0))
        wedge = F(lambda p, u=up, s=side: np.maximum(np.abs((p - hub) @ s) * 0.545 - (p - hub) @ u * 0.839 + 0.012, p[:, 2] - hub[2] - 0.02))
        rib = lock([tuple(mid + up * 0.258 + np.array((0, 0, 0.10))), tuple(mid + up * 0.250 + np.array((0, 0, -0.16))), tuple(mid + up * 0.150 + np.array((0, 0, -0.355))), tuple(mid + up * 0.030 + np.array((0, 0, -0.475)))], [0.050, 0.044, 0.034, 0.010], n=16)
        m.add(U(both(cut(bud(0.0), bud(0.046), 0.008), wedge, k=0.012), rib, k=0.03), HIDE, "jaw_" + n, 0.0115, 1000, tone=lambda p: 0.84 + 0.20 * sm(-0.2, -0.55, p[:, 2]))
        m.add(both(cut(bud(0.040), bud(0.058)), wedge.grow(-0.010)), ACC, "jaw_" + n, 0.0100, 520, tone=flat(0.95))
        teeth = []
        for q in range(6):
            f = q / 5.0
            z = -0.02 - 0.50 * f
            r = 0.232 * math.sqrt(max(1 - ((z - (mid[2] - hub[2])) / 0.440) ** 2, 0.02))
            for s_ in (-1, 1):
                e = up * r * 0.53 + side * s_ * r * 0.80
                b_ = hub + e + np.array((0, 0, z))
                teeth.append(cap(tuple(b_), tuple(b_ - up * 0.080 + side * s_ * 0.004), 0.0190, 0.003))
        m.add(U(*teeth), BONE, "jaw_" + n, 0.0075, 720)
    m.add(ell(tuple(hub + np.array((0, 0, -0.03))), (0.150, 0.150, 0.080)), DARK, "head", 0.0120, 260)
    m.add(ell((0.205, 1.30, 0.075), (0.050, 0.055, 0.050)).sym(), EYE, "head", 0.0080, 260)
    m.add(ell((0.232, 1.305, 0.045), (0.018, 0.036, 0.018)).sym(), PUPIL, "head", 0.0055, 120)
    # Digging hands.
    for s, x in (("r", 1), ("l", -1)):
        arm = U(cap((0.27 * x, 0.30, 0.0), (0.42 * x, 0.20, -0.14), 0.085, 0.070), ell((0.46 * x, 0.13, -0.22), (0.105, 0.060, 0.110)), k=0.04)
        m.add(arm, HIDE, "claw_" + s, 0.0125, 420, tone=flat(0.9))
        m.add(U(*[cap((x * (0.46 + 0.052 * k), 0.12, -0.28 + 0.012 * abs(k)), (x * (0.475 + 0.075 * k), 0.035, -0.43 + 0.02 * abs(k)), 0.026, 0.005) for k in (-1, 0, 1)]), BONE, "claw_" + s, 0.0082, 420)
    m.bake(reach=0.35, ground=-0.2).save()


def burrow_mound():
    """What you see before that: a hump of turned ground with something under it."""
    m = Model("burrow_mound")
    g = np.random.default_rng(4)
    hump = ell((0, -0.10, 0.05), (0.62, 0.42, 0.78)).plus(lambda p: -0.028 * np.sin(p[:, 0] * 11) * np.sin(p[:, 2] * 9 + 1) - 0.012 * np.sin(p[:, 0] * 27 + p[:, 2] * 23))
    m.add(both(hump, above(-0.02), k=0.02), HIDE, None, 0.0220, 1300, tone=tone(0.74, 1.12, 0.0, 0.32))
    lumps = []
    for k in range(20):
        a = k * 2.39996
        r = 0.50 + 0.26 * g.random()
        s = 0.045 + 0.070 * g.random()
        lumps.append(ell((math.sin(a) * r * 0.92, s * 0.35, 0.05 + math.cos(a) * r * 1.12), (s, s * 0.8, s * 1.1), (0, 60 * g.random(), 0)))
    m.add(U(*lumps), DARKER, None, 0.0170, 900, tone=flat(1.05))
    # Three plates along its back break the surface.
    m.add(U(*[ell((0, 0.27 - 0.045 * k, -0.18 + 0.27 * k), (0.045, 0.155 - 0.02 * k, 0.115), (-28, 0, 0)) for k in range(3)]), BONE, None, 0.0130, 420, tone=tone(0.7, 1.05, 0.15, 0.4))
    m.bake(reach=0.3, ground=0.0).save()


def hushlight():
    J = {"body": (None, (0, 1.30, 0)), "lamp": ("body", (0, 1.36, 0)), "tail": ("body", (0, 0.98, 0.04)), "wing_r": ("body", (0.10, 1.42, 0.10)), "wing_l": ("body", (-0.10, 1.42, 0.10)), "hand_r": ("body", (0.20, 1.18, -0.06)), "hand_l": ("body", (-0.20, 1.18, -0.06))}
    m = Model("hushlight", J)
    # The lamp: a caged flame where a face ought to be.
    m.add(rev((0, 1.20, 0), [(0, 0.0), (0.105, 0.012), (0.120, 0.090), (0.112, 0.190), (0.070, 0.275), (0, 0.300)], 0.004), EYE, "lamp", 0.0095, 620, tone=tone(0.85, 1.25, 1.18, 1.46))
    m.add(U(*[lock([(math.cos(a) * 0.112, 1.195, math.sin(a) * 0.112), (math.cos(a) * 0.150, 1.300, math.sin(a) * 0.150), (math.cos(a) * 0.125, 1.420, math.sin(a) * 0.125), (math.cos(a) * 0.045, 1.505, math.sin(a) * 0.045)], [0.0085, 0.0085, 0.0085, 0.0085], n=14) for a in [math.radians(30 + 60 * k) for k in range(6)]],
            tor((0, 1.195, 0), 0.112, 0.0135), tor((0, 1.300, 0), 0.150, 0.0085), rev((0, 1.155, 0), [(0, 0), (0.060, 0.004), (0.110, 0.030), (0.115, 0.046), (0, 0.050)], 0.004)), GOLD, "lamp", 0.0068, 1500)
    m.add(ell((0.045, 1.330, -0.132), (0.019, 0.034, 0.014), (0, 0, 14)).sym(), DARK, "lamp", 0.0055, 200)
    # A hood with the front cut away, thrown up into a point behind.
    hood = lock([(0, 1.02, 0.03), (0, 1.22, 0.05), (0, 1.42, 0.045), (0, 1.60, 0.085), (0, 1.76, 0.20), (0, 1.80, 0.32)], [0.235, 0.232, 0.225, 0.150, 0.060, 0.008], n=30).plus(lambda p: -0.012 * np.sin(np.arctan2(p[:, 0], p[:, 2]) * 7) * sm(1.45, 1.10, p[:, 1]))
    void = U(ell((0, 1.315, -0.155), (0.150, 0.215, 0.23)), ell((0, 1.31, -0.02), (0.170, 0.205, 0.170)), k=0.03)
    m.add(cut(hood, void, 0.02), HIDE, "body", 0.0110, 1900, tone=tone(0.74, 1.12, 0.95, 1.7))
    m.add(cut(both(hood.grow(-0.012), void.grow(0.016)), void.grow(-0.001), 0.0), DARK, "body", 0.0115, 700)
    rim = [(0.0, 1.535, -0.110), (0.105, 1.480, -0.150), (0.158, 1.330, -0.158), (0.128, 1.170, -0.176), (0.0, 1.105, -0.190)]
    m.add(U(lock(rim, [0.016] * 5, n=22), lock([(-x, y, z) for x, y, z in rim], [0.016] * 5, n=22)), GOLD, "body", 0.0072, 620)
    # Rags instead of legs.
    rags = []
    g = np.random.default_rng(9)
    for k in range(9):
        a = k * 2 * math.pi / 9 + 0.2
        r0 = 0.165
        L = 0.40 + 0.26 * g.random()
        w = 0.6 * (g.random() - 0.5)
        rags.append(lock([(math.sin(a) * r0, 1.08, 0.03 + math.cos(a) * r0), (math.sin(a) * r0 * 1.05, 1.08 - L * 0.4, 0.05 + math.cos(a) * r0), (math.sin(a + w) * r0 * 0.8, 1.08 - L * 0.75, 0.09 + math.cos(a + w) * r0 * 0.8), (math.sin(a + w) * r0 * 0.6, 1.08 - L, 0.15 + math.cos(a + w) * r0 * 0.6)], [0.070, 0.060, 0.038, 0.004], 0.34, (math.sin(a), 0, math.cos(a)), 14))
    m.add(U(*rags, k=0.02), HIDE, "tail", 0.0105, 1300, tone=tone(0.62, 0.95, 0.4, 1.05))
    # Moth wings, with eyes on them.
    for s, x in (("r", 1), ("l", -1)):
        P = [(0.09, 1.44), (0.34, 1.72), (0.62, 1.80), (0.76, 1.66), (0.70, 1.44), (0.55, 1.30), (0.60, 1.10), (0.50, 0.93), (0.33, 0.92), (0.18, 1.10), (0.09, 1.30)]
        o_ = outline([(x * a, b) for a, b in P], "z")
        sheet = F(lambda p, o_=o_: np.maximum(o_(p), np.abs(p[:, 2] - 0.13 - 0.10 * np.abs(p[:, 0]) + 0.012 * np.sin(np.abs(p[:, 0]) * 26 - (p[:, 1] - 1.4) * 9)) - 0.0075))
        m.add(sheet, ACC2, "wing_" + s, 0.0105, 1100, tone=lambda p: 0.72 + 0.50 * sm(0.15, 0.72, np.abs(p[:, 0])))
        for (cx, cy, r) in ((0.545, 1.590, 0.092), (0.415, 1.065, 0.062)):
            spot = lambda rr, cx=cx, cy=cy: F(lambda p: np.maximum(np.hypot(p[:, 0] - x * cx, p[:, 1] - cy) - rr, np.abs(p[:, 2] - 0.13 - 0.10 * np.abs(p[:, 0]) + 0.012 * np.sin(np.abs(p[:, 0]) * 26 - (p[:, 1] - 1.4) * 9)) - (0.0125 if rr > r * 0.7 else 0.0165)))
            m.add(spot(r), GOLD, "wing_" + s, 0.0085, 320)
            m.add(spot(r * 0.58), DARK, "wing_" + s, 0.0075, 240)
        m.add(U(cap((0.17 * x, 1.18, -0.02), (0.29 * x, 1.12, -0.17), 0.040, 0.026), ell((0.30 * x, 1.115, -0.19), (0.040, 0.034, 0.048)), *[cap((x * (0.30 + 0.020 * k), 1.110, -0.22), (x * (0.305 + 0.034 * k), 1.080, -0.300), 0.0125, 0.004) for k in (-1, 0, 1)], k=0.014), DARK, "hand_" + s, 0.0075, 420)
    m.bake(reach=0.25).save()


CAST = (spinejack, burrowmaw, burrow_mound, hushlight)

if __name__ == "__main__":
    bpy.ops.wm.read_factory_settings(use_empty=True)
    if "--only" in sys.argv:
        for name in sys.argv[sys.argv.index("--only") + 1].split(","):
            globals()[name]()
    else:
        for f in CAST:
            f()
    print("STRAYS DONE")
