# The Lodger: a hermit crab the size of a harbour, and what it's living under; and the
# Keeper's Pane, a shield made out of a lighthouse (see sdfkit.py). Creature and scenery
# slots: 0 shell, 1 limb, 2 moss, 3 timber, 4 limb bands, 5 glow, 8 brass, 10 dark,
# 12 barnacle, 15 white. The pane keeps to Gear's slots.
import os
import sys

sys.path.append(os.path.dirname(os.path.abspath(__file__)))
from make_people import *
from make_beasts import flat, tone, chunk
from sdfkit import _n

SH, LIMB, MOSS_, TIM, BANDS, GLOW, BRS, DRK, IRONS, BARN, WHT = 0, 1, 2, 3, 4, 5, 8, 10, 11, 12, 15


def ld_shell():
    """The shell, seen as an isle: flat on top at 1.85 out to 5.8, a shelf at 0.7 out to 8.
    A mouth under the edge on -z where the owner looks out."""
    m = Model("ld_shell")
    A = dict(lo=(-12.2, -4.4, -12.2), hi=(12.2, 3.2, 12.2))
    prof = [(0, -4.2), (11.4, -4.2), (10.9, -2.6), (9.6, -0.6), (8.3, 0.52), (7.9, 0.72), (6.95, 0.80), (6.7, 1.35), (6.0, 1.80), (5.4, 1.84), (0, 1.84)]
    base = rev((0, 0, 0), prof, 0.10)
    # The whorl: one rib winding down and out, and growth lines between.
    def whorl(p):
        a = np.arctan2(p[:, 0], p[:, 2])
        r = np.hypot(p[:, 0], p[:, 2])
        side = sm(6.2, 7.2, r)
        turn_ = (a / math.tau + (1.9 - p[:, 1]) * 0.52) % 1
        rib = np.exp(-((np.minimum(turn_, 1 - turn_)) / 0.085) ** 2)
        lines = np.sin(a * 46 + p[:, 1] * 3) * 0.035
        return -side * (0.72 * rib + lines) - 0.05 * np.sin(p[:, 0] * 1.3 + 1) * np.sin(p[:, 2] * 1.1) * side
    shell = base.plus(whorl)
    mouth = ell((0, -0.9, -10.2), (3.3, 1.55, 3.2))
    m.add(both(cut(shell, mouth, 0.25), above(-4.2)), SH, None, 0.150, 12000, tone=lambda p: (0.74 + 0.32 * sm(-3.5, 1.8, p[:, 1])) * (0.88 + 0.24 * sm(-0.2, 0.5, np.sin((np.arctan2(p[:, 0], p[:, 2]) / math.tau + (1.9 - p[:, 1]) * 0.52) * math.tau * 2))), **A)
    m.add(both(both(ell((0, -0.9, -8.9), (3.1, 1.45, 2.3)), F(lambda p: -p[:, 2] - 9.2)), above(-3.0)), DRK, None, 0.20, 500, tone=flat(0.7), **A)
    # Turf over the top, hanging over in tongues.
    edge = lambda p: 6.05 + 0.35 * np.sin(np.arctan2(p[:, 0], p[:, 2]) * 9 + 1) + 0.22 * np.sin(np.arctan2(p[:, 0], p[:, 2]) * 23)
    turf = both(shell.grow(0.085), F(lambda p: np.hypot(p[:, 0], p[:, 2]) - edge(p)))
    m.add(cut(both(turf, above(1.05)), shell.grow(-0.05)), MOSS_, None, 0.120, 5200, tone=lambda p: 0.90 + 0.14 * np.sin(p[:, 0] * 0.9) * np.sin(p[:, 2] * 1.1 + 1), **A)
    # Barnacles in colonies.
    g = np.random.default_rng(12)
    bs = []
    for _ in range(11):
        a0, y0 = g.random() * math.tau, -0.3 + 1.0 * g.random()
        for _k in range(5):
            a, y = a0 + 0.09 * g.normal(), y0 + 0.28 * g.normal()
            r = 8.55 - 1.10 * (y - 0.4) + (0.4 if y < 0.2 else 0)
            s = 0.16 + 0.15 * g.random()
            c = np.array((math.sin(a) * r, y, math.cos(a) * r))
            out = _n(np.array((math.sin(a), 0.7, math.cos(a))))
            bs.append(cut(cap(tuple(c - out * s * 0.5), tuple(c + out * s), s, s * 0.50), ell(tuple(c + out * s * 1.35), s * 0.42)))
    m.add(U(*bs), BARN, None, 0.070, 3400, tone=lambda p: 0.85 + 0.2 * np.sin(p[:, 0] * 5 + p[:, 1] * 7), **A)
    m.bake(reach=1.6).save()


def ld_leg():
    """One walking leg: hip at the origin, out along +x, up over a knee and down into the water."""
    m = Model("ld_leg")
    A = dict(lo=(-1.0, -5.4, -1.2), hi=(7.4, 3.2, 1.2))
    P = [(0, 0, 0), (1.5, 1.35, 0), (3.2, 1.75, 0.05), (4.7, 0.55, 0.1), (5.6, -1.7, 0.1), (5.9, -4.8, 0)]
    R = [0.55, 0.62, 0.66, 0.50, 0.40, 0.08]
    leg = lock(P, R, 0.86, (0, 0, 1), n=44)
    joints = U(*[ell(q, r) for q, r in (((1.5, 1.35, 0), 0.70), ((3.9, 1.35, 0.08), 0.66), ((5.45, -1.2, 0.1), 0.47))])
    m.add(U(leg, joints, k=0.10), LIMB, None, 0.085, 2600, tone=lambda p: 0.82 + 0.24 * sm(-3, 1.8, p[:, 1]), **A)
    bands_ = both(U(leg, joints, k=0.10).grow(0.035), F(lambda p: np.minimum(np.minimum(np.abs(p[:, 0] - 2.45) - 0.20, np.abs(p[:, 0] - 3.05) - 0.10), np.maximum(np.abs(p[:, 1] + 0.35) - 0.22, 4.4 - p[:, 0]))))
    m.add(bands_, BANDS, None, 0.070, 1100, **A)
    m.add(U(*[cap((x, y, z), (x - 0.10, y + 0.42, z * 1.4), 0.12, 0.01) for x, y, z in ((1.9, 2.05, 0.2), (2.6, 2.28, -0.2), (3.3, 2.18, 0.2), (4.2, 1.50, -0.15))]), WHT, None, 0.050, 420, **A)
    m.bake(reach=1.0).save()


def ld_claw():
    """The big one. Wrist at the origin, reaching along -z; the moving finger is ld_thumb."""
    m = Model("ld_claw")
    A = dict(lo=(-2.0, -1.6, -5.2), hi=(2.0, 2.2, 1.2))
    arm = lock([(0, 0, 0.6), (0, 0.15, -0.4), (0, 0.12, -1.2)], [0.62, 0.66, 0.74], n=20)
    palm = ell((0, 0.10, -2.15), (1.12, 0.92, 1.35))
    fing = lock([(-0.30, -0.15, -2.6), (-0.62, -0.20, -3.6), (-0.42, 0.00, -4.5), (0.02, 0.18, -4.95)], [0.66, 0.50, 0.32, 0.06], n=26)
    teeth = U(*[ell((-0.12 + 0.10 * i * 0.3, -0.02 + 0.05 * i, -3.25 - 0.36 * i), 0.13 - 0.012 * i) for i in range(4)])
    body = U(arm, palm, fing, k=0.22).plus(lambda p: -0.05 * np.maximum(np.sin(p[:, 0] * 6 + 1) * np.sin(p[:, 2] * 5.2) * np.sin(p[:, 1] * 6 + 2), 0))
    m.add(body, LIMB, None, 0.080, 3400, tone=lambda p: 0.84 + 0.24 * sm(-1, 1, p[:, 1]), **A)
    m.add(both(body.grow(0.035), F(lambda p: np.minimum(np.abs(p[:, 2] + 0.75) - 0.18, np.abs(p[:, 2] + 0.25) - 0.09))), BANDS, None, 0.065, 900, **A)
    m.add(U(teeth, both(fing.grow(0.02), F(lambda p: p[:, 2] + 4.45))), WHT, None, 0.055, 520, **A)
    m.bake(reach=0.9).save()


def ld_thumb():
    """Hinged at the origin, along -z."""
    m = Model("ld_thumb")
    A = dict(lo=(-1.4, -1.0, -3.0), hi=(1.4, 1.4, 0.9))
    f = lock([(0, 0, 0.35), (0.42, 0.12, -0.7), (0.34, 0.14, -1.7), (-0.05, 0.10, -2.45)], [0.50, 0.46, 0.30, 0.05], n=24)
    m.add(f, LIMB, None, 0.065, 1100, tone=lambda p: 0.88 + 0.2 * sm(-0.5, 0.6, p[:, 1]), **A)
    m.add(U(both(f.grow(0.02), F(lambda p: p[:, 2] + 1.95)), *[ell((0.02 + 0.03 * i, 0.06, -0.75 - 0.36 * i), 0.11) for i in range(4)]), WHT, None, 0.050, 420, **A)
    m.bake(reach=0.7).save()


def ld_eye():
    """On a stalk, foot at the origin, looking along -z. The lid's heavy. It's been a long year."""
    m = Model("ld_eye")
    A = dict(lo=(-0.9, -0.5, -0.95), hi=(0.9, 3.5, 0.9))
    m.add(lock([(0, -0.3, 0.1), (0.02, 0.8, 0.12), (0, 1.7, 0.05), (0, 2.35, 0)], [0.34, 0.27, 0.24, 0.32], n=26), LIMB, None, 0.055, 900, tone=lambda p: 0.8 + 0.25 * sm(0, 2.4, p[:, 1]), **A)
    m.add(tor((0, 1.15, 0.10), 0.245, 0.055), BANDS, None, 0.040, 260, **A)
    c = (0, 2.72, -0.05)
    m.add(ell(c, (0.55, 0.52, 0.52)), WHT, None, 0.050, 600, tone=flat(1.0), **A)
    m.add(ell((0, 2.66, -0.44), (0.25, 0.27, 0.16)), DRK, None, 0.035, 260, tone=flat(1.0), **A)
    m.add(ell((0.09, 2.78, -0.585), (0.065, 0.075, 0.04)), WHT, None, 0.025, 90, tone=flat(1.2), **A)
    lid = both(ell(c, (0.60, 0.575, 0.575)), F(lambda p: 2.80 - 0.14 * p[:, 0] - 0.30 * (p[:, 2] + 0.05) - p[:, 1]))
    m.add(cut(lid, ell(c, (0.53, 0.50, 0.50))), LIMB, None, 0.045, 700, tone=flat(1.05), **A)
    m.bake(reach=0.5).save()


def ld_ledge():
    """Somebody's idea of a stair: two boards on a bracket. Top at 0, wall on +z."""
    m = Model("ld_ledge")
    m.add(U(box((-0.42, -0.07, -0.05), (0.39, 0.065, 0.62), 0.02, (0, 1.5, 0)), box((0.42, -0.075, 0.0), (0.39, 0.065, 0.60), 0.02, (0, -2.0, 1.0))), TIM, None, 0.030, 700, tone=lambda p: 0.9 + 0.14 * np.sin(np.floor(p[:, 0] * 1.2 + 4) * 3))
    m.add(U(box((0, -0.18, 0.0), (0.72, 0.05, 0.07), 0.01), *[cap((x, -0.20, -0.38), (x, -0.86, 0.62), 0.055) for x in (-0.55, 0.55)], *[box((x, -0.18, 0.15), (0.06, 0.05, 0.50), 0.01) for x in (-0.55, 0.55)]), TIM, None, 0.028, 700, tone=flat(0.7))
    m.add(U(*[ell((x, 0.004, z), 0.030) for x in (-0.62, -0.22, 0.22, 0.62) for z in (-0.35, 0.35)]), DRK, None, 0.016, 260)
    m.bake(reach=0.4).save()


def ld_gallery():
    """Iron deck round the top of the tower, 1.25 to 2.75 out, top at 0. The stair comes up through
    the gap, 120 degrees wide, middle on -z."""
    m = Model("ld_gallery")
    A = dict(lo=(-3.0, -0.8, -3.0), hi=(3.0, 1.3, 3.0))
    gap = lambda p: 0.5 - np.abs(np.arctan2(p[:, 0], -p[:, 2])) / math.radians(120)
    ring_ = both(cyl((0, -0.06, 0), 2.75, 0.065, 0.02), F(lambda p: 1.22 - np.hypot(p[:, 0], p[:, 2])))
    m.add(cut(ring_, F(lambda p: -gap(p) * 2.2)).plus(lambda p: 0.014 * (np.abs(((np.hypot(p[:, 0], p[:, 2]) / 0.25) % 1) - 0.5) > 0.44)), IRONS, None, 0.050, 2200, tone=flat(1.0), **A)
    P = [math.radians(a) for a in np.linspace(62, 298, 13)]
    at = lambda a, y, r=2.66: (math.sin(a) * r, y, -math.cos(a) * r)
    m.add(U(*[cap(at(a, -0.05), at(a, 0.98), 0.038) for a in P], *[ell(at(a, 1.02), 0.062) for a in P]), IRONS, None, 0.030, 1500, tone=flat(1.1), **A)
    m.add(U(*[cap(at(P[i], y), at(P[i + 1], y), 0.026) for i in range(12) for y in (0.52, 0.94)]), IRONS, None, 0.028, 1300, tone=flat(1.1), **A)
    m.add(U(*[cap(at(a, -0.10, 2.35), at(a, -0.72, 1.30), 0.045) for a in P[::2]]), IRONS, None, 0.036, 700, tone=flat(0.8), **A)
    m.bake(reach=0.4).save()


def pane():
    """The Keeper's Pane: a lighthouse lens you can hide behind. Faces -y like the buckler."""
    m = Model("pane")
    W, W2, GL, CL, C2, GS, _6, LE, BR, AC, DK, SL = range(12)
    dome = ell((0, 0.40, 0), 0.52)
    r_ = lambda p: np.hypot(p[:, 0], p[:, 2])
    lens = both(dome.shell(0.022).plus(lambda p: -0.016 * np.abs(((r_(p) / 0.062) % 1) - 0.5)), cyl((0, 0, 0), 0.325, 0.4))
    m.add(both(lens, below(0.16)), GS, vox=0.0085, tris=2600, tone=lambda p: 0.92 + 0.12 * np.cos(r_(p) / 0.062 * math.tau))
    m.add(both(ell((0, -0.088, 0), (0.072, 0.050, 0.072)), below(0.2)), GL, vox=0.0075, tris=320, tone=flat(1.0))
    ry = 0.40 - math.sqrt(0.52 ** 2 - 0.330 ** 2)
    m.add(U(tor((0, ry + 0.006, 0), 0.330, 0.024), tor((0, -0.092, 0), 0.080, 0.012)), BR, vox=0.0085, tris=1100)
    bars = U(*[lock([(math.sin(a) * r, 0.40 - math.sqrt(0.52 ** 2 - r * r) - 0.012, math.cos(a) * r) for r in (0.085, 0.16, 0.24, 0.325)], [0.010] * 4, n=12) for a in np.arange(6) * math.pi / 3])
    m.add(bars, BR, vox=0.0068, tris=900, tone=flat(0.9))
    m.add(U(*[ell((math.sin(a) * 0.330, ry + 0.004, math.cos(a) * 0.330), 0.034) for a in np.arange(6) * math.pi / 3]), SL, vox=0.0075, tris=420)
    m.add(lock([(-0.11, -0.02, 0.0), (-0.06, 0.055, 0.0), (0.06, 0.055, 0.0), (0.11, -0.02, 0.0)], [0.028, 0.026, 0.026, 0.028], 0.3, (0, 1, 0), 12), LE, vox=0.007, tris=260)
    m.bake(reach=0.2).save()


CAST = (ld_shell, ld_leg, ld_claw, ld_thumb, ld_eye, ld_ledge, ld_gallery, pane)

if __name__ == "__main__":
    bpy.ops.wm.read_factory_settings(use_empty=True)
    for name in sys.argv[sys.argv.index("--only") + 1].split(",") if "--only" in sys.argv else [f.__name__ for f in CAST]:
        globals()[name]()
    print("LODGER DONE")
