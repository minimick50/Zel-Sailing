# Old Many, who lives in the Long Dark: one arm (there are more) and the head they belong
# to. The arm is a chain of nine joints so it can curl. Slots are Beasts': 0 hide,
# 1 belly, 2 mottling, 3 beak, 4 sucker, 5 eye, 6 pupil, 10 dark.
import os
import sys

sys.path.append(os.path.dirname(os.path.abspath(__file__)))
from sdfkit import *
from sdfkit import _n
from make_strays import sm, tone, flat, around

HIDE, BELLY, DARKER, BONE, ACC, EYE, PUPIL, DARK = 0, 1, 2, 3, 4, 5, 6, 10
N, STEP = 9, 0.44


def radius(y):
    t = np.clip(y / (N * STEP), 0, 1)
    return 0.335 * (1 - t) ** 0.78 + 0.040


def chain(p):
    """Each stretch of the arm follows the joint below it, blending over the bend."""
    y = np.clip(p[:, 1] / STEP, 0, N - 1e-3)
    k = np.clip(np.floor(y - 0.25), 0, N - 1).astype(int)
    f = sm(0.0, 0.5, y - 0.25 - np.floor(y - 0.25) - 0.5) if False else np.clip((y - k - 0.75) / 0.5, 0, 1)
    f = np.where(k >= N - 1, 0, f * f * (3 - 2 * f))
    out = {}
    for j in range(N):
        w = np.where(k == j, 1 - f, 0.0) + np.where(k == j - 1, f, 0.0)
        out["seg%d" % j] = w
    # Only four bones to a point; the rest are nothing anyway.
    return out


def kr_arm():
    J = {}
    for k in range(N):
        J["seg%d" % k] = (None if k == 0 else "seg%d" % (k - 1), (0, k * STEP, 0))
    m = Model("kr_arm", J)
    L = N * STEP
    limb = F(lambda p: (np.maximum(np.hypot(p[:, 0], p[:, 2] * np.where(p[:, 2] < 0, 1.18, 1.0)) - radius(p[:, 1]), p[:, 1] - L) * 0.86)).plus(lambda p: -0.010 * np.sin(p[:, 1] * 24) * (1 - p[:, 1] / L))
    limb = U(limb, ell((0, L, 0), 0.055), k=0.03)
    lo, hi = (-0.5, -0.9, -0.5), (0.5, L + 0.12, 0.5)
    m.add(limb, HIDE, chain, 0.0185, 3000, tone=lambda p: 0.72 + 0.34 * sm(-0.4, 2.8, p[:, 1]), lo=lo, hi=hi)
    pale = both(limb.grow(0.006), F(lambda p: p[:, 2] + radius(p[:, 1]) * 0.30), k=0.012)
    m.add(pale, BELLY, chain, 0.0175, 1600, tone=lambda p: 0.86 + 0.18 * sm(0, 3, p[:, 1]), lo=lo, hi=hi)
    cups, rims = [], []
    y = -0.30
    side = 1
    while y < L - 0.10:
        r = float(radius(y))
        s = max(r * 0.36, 0.018)
        c = np.array((side * r * 0.42, y, -(r / 1.18) * 0.90 - 0.004))
        rims.append(tor(tuple(c), s * 0.74, s * 0.30, "z", squash=(1, 1)))
        cups.append(ell(tuple(c + np.array((0, 0, 0.006))), (s * 0.62, s * 0.62, s * 0.22)))
        y += s * 1.18 + 0.012
        side = -side
    m.add(U(*rims), ACC, chain, 0.0125, 3000, lo=lo, hi=hi)
    m.add(U(*cups), DARK, chain, 0.0130, 700, tone=flat(1.6), lo=lo, hi=hi)
    g = np.random.default_rng(7)
    spots = []
    for k in range(34):
        y = -0.2 + (L - 0.3) * ((k * 0.618) % 1)
        a = math.pi * (0.12 + 0.76 * ((k * 0.414) % 1))
        r = float(radius(y))
        s = r * (0.16 + 0.16 * g.random())
        spots.append(ell((math.cos(a) * r, y, math.sin(a) * r), (s, s * 1.5, s)))
    m.add(both(limb.grow(0.0065), U(*spots)), DARKER, chain, 0.0150, 1100, lo=lo, hi=hi)
    m.bake(reach=0.3).save()


def kr_head():
    BIG = dict(lo=(-2.0, -1.2, -1.6), hi=(2.0, 3.1, 2.5))
    m = Model("kr_head", {"body": (None, (0, 0.6, 0)), "mantle": ("body", (0, 1.25, 0.45)), "lid_r": ("body", (0.60, 0.98, -0.52)), "lid_l": ("body", (-0.60, 0.98, -0.52)), "beak_u": ("body", (0, 0.42, -0.62)), "beak_d": ("body", (0, 0.30, -0.58))})
    face = U(ell((0, 0.70, -0.05), (0.98, 0.74, 0.86)), ell((0, 0.20, -0.10), (1.05, 0.60, 0.95)), k=0.25)
    crown = lock([(0, 0.90, 0.05), (0, 1.55, 0.35), (0, 2.15, 0.85), (0, 2.55, 1.45), (0, 2.68, 1.95)], [0.86, 0.90, 0.74, 0.42, 0.10], n=30)
    ridge = lambda p: -0.030 * np.sin(p[:, 0] * 9) * sm(1.0, 2.0, p[:, 1])
    whole = U(face, crown, k=0.28).plus(ridge)
    sock = ell((0.66, 0.95, -0.52), (0.30, 0.30, 0.26)).sym()
    maw = ell((0, 0.34, -0.92), (0.34, 0.30, 0.34))
    w_ = lambda p: {"body": 1 - sm(1.0, 1.7, p[:, 1] + p[:, 2] * 0.5), "mantle": sm(1.0, 1.7, p[:, 1] + p[:, 2] * 0.5)}
    m.add(cut(cut(whole, sock, 0.05), maw, 0.05), HIDE, w_, 0.0330, 4200, tone=tone(0.66, 1.10, -0.2, 2.4), **BIG)
    brow = lock([(0.22, 1.16, -0.86), (0.58, 1.34, -0.80), (0.96, 1.16, -0.52), (1.04, 0.86, -0.36)], [0.07, 0.115, 0.105, 0.05], n=18).sym()
    m.add(brow, DARKER, "body", 0.0260, 1100, tone=flat(0.95))
    m.add(ell((0.64, 0.95, -0.52), (0.275, 0.275, 0.255)).sym(), EYE, "body", 0.0240, 900)
    bar = both(ell((0.64, 0.95, -0.52), (0.285, 0.285, 0.265)), F(lambda p: np.maximum(np.abs(p[:, 1] - 0.95 - 0.12 * np.sin((np.abs(p[:, 0]) - 0.64) * 8)) - 0.050, np.maximum(np.abs(np.abs(p[:, 0]) - 0.66) - 0.185, p[:, 2] + 0.52))))
    m.add(bar, PUPIL, "body", 0.0160, 500)
    lid = both(ell((0.64, 0.95, -0.52), (0.315, 0.315, 0.290)), above(0.985, (0.0, 0.0)), k=0.01)
    m.add(both(lid, F(lambda p: 0.05 - np.abs(p[:, 0]))), HIDE, "lid_r", 0.0230, 620, mirror=True, tone=flat(0.86))
    for n, s, y0 in (("beak_u", 1, 0.42), ("beak_d", -1, 0.27)):
        b = lock([(0, y0, -0.56), (0, y0 + 0.055 * s, -0.86), (0, y0 - 0.02 * s, -1.10), (0, y0 - 0.115 * s, -1.20)], [0.215, 0.185, 0.095, 0.016], 0.82, (1, 0, 0), n=18)
        m.add(both(b, F(lambda p, s=s, y0=y0: (y0 - 0.075 * s - p[:, 1]) * s - 0.06), k=0.012), BONE, n, 0.0190, 620, tone=lambda p: 1.1 - 0.5 * sm(-0.8, -1.15, p[:, 2]))
    m.add(ell((0, 0.34, -0.66), (0.29, 0.25, 0.18)), DARK, "body", 0.0300, 300)
    # Stumps of arms, going down out of sight, and barnacles where it has lain still.
    st = []
    for k in range(8):
        a = k * math.pi / 4 + 0.39
        st.append(lock([(math.sin(a) * 0.62, 0.06, -0.05 + math.cos(a) * 0.56), (math.sin(a) * 1.12, -0.26, -0.05 + math.cos(a) * 1.04), (math.sin(a) * 1.52, -0.75, -0.05 + math.cos(a) * 1.45)], [0.36, 0.30, 0.25], n=12))
    m.add(U(*st, k=0.10), HIDE, "body", 0.0340, 1900, tone=tone(0.55, 0.85, -0.7, 0.2), **BIG)
    g = np.random.default_rng(3)
    B, S_ = [], []
    for d in around(70, 0.8):
        if d[1] < 0.1 or d[2] < 0.05:
            continue
        o = np.array((0, 1.15, 0.45))
        q = snap(whole, np.array([o + d * np.array((0.95, 1.3, 1.0))]), 0.3, 8)[0]
        if g.random() < 0.30:
            r = 0.050 + 0.045 * g.random()
            B.append(cut(ell(tuple(q), (r, r, r)), ell(tuple(q + d * r * 0.9), r * 0.55), 0.01))
        else:
            r = 0.09 + 0.12 * g.random()
            S_.append(ell(tuple(q), (r, r * 1.3, r)))
    m.add(U(*B), BONE, "mantle", 0.0190, 1100, tone=flat(0.85), **BIG)
    m.add(both(whole.grow(0.010), U(*S_)), DARKER, "mantle", 0.0260, 1300, **BIG)
    m.bake(reach=0.7).save()


CAST = (kr_arm, kr_head)

if __name__ == "__main__":
    bpy.ops.wm.read_factory_settings(use_empty=True)
    if "--only" in sys.argv:
        for name in sys.argv[sys.argv.index("--only") + 1].split(","):
            globals()[name]()
    else:
        for f in CAST:
            f()
    print("KRAKEN DONE")
