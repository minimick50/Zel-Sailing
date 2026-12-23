# The Mainland's goats, and the one in charge of them. Both walk on the wolf's joints, so one pose
# does for all. Slots: 0 coat, 1 pale parts, 2 shaggy, 3 horn, 4 moss, 7 sash, 8 brass, 10 dark.
import os
import sys

sys.path.append(os.path.dirname(os.path.abspath(__file__)))
from make_people import *
from make_beasts import eyeball, flat, tone
from make_frost import fur
from sdfkit import _n

COAT, PALE, SHAG, HORN, MOSS, SASH, BRS, DRK = 0, 1, 2, 3, 4, 7, 8, 10


def bones(h, back, neck, wide):
    J = {"body": (None, (0, h, 0.05)), "head": ("body", (0, h + neck, -0.44)), "jaw": ("head", (0, h + neck + 0.02, -0.62)), "tail": ("body", (0, h + 0.18, back)), "tail2": ("tail", (0, h + 0.28, back + 0.12))}
    for s, x in (("r", 1), ("l", -1)):
        J["fore_" + s] = ("body", (x * wide, h - 0.04, -0.26))
        J["paw_" + s] = ("fore_" + s, (x * wide, h * 0.50, -0.25))
        J["hind_" + s] = ("body", (x * wide, h - 0.02, back - 0.16))
        J["hock_" + s] = ("hind_" + s, (x * wide, h * 0.52, back - 0.08))
    return J


def legs(m, h, back, wide, r, shag):
    f = U(ell((wide, h - 0.06, -0.26), (0.085 * r, 0.15, 0.10 * r)), cap((wide, h - 0.12, -0.26), (wide, h * 0.50, -0.25), 0.058 * r, 0.040 * r), k=0.03)
    m.add(fur(f, 0.006, 60), COAT, "fore_r", 0.0120, 360, mirror=True)
    m.add(cap((wide, h * 0.50, -0.25), (wide, 0.10, -0.265), 0.038 * r, 0.034 * r), PALE, "paw_r", 0.0110, 200, mirror=True, tone=flat(0.92))
    b = back - 0.16
    q = U(ell((wide, h - 0.04, b), (0.095 * r, 0.17, 0.14 * r)), cap((wide, h - 0.16, b - 0.02), (wide, h * 0.52, b + 0.08), 0.066 * r, 0.040 * r), k=0.04)
    m.add(fur(q, 0.006, 60), COAT, "hind_r", 0.0120, 380, mirror=True)
    m.add(cap((wide, h * 0.52, b + 0.08), (wide, 0.10, b + 0.02), 0.038 * r, 0.034 * r), PALE, "hock_r", 0.0110, 200, mirror=True, tone=flat(0.92))
    # Cloven.
    for z, j in ((-0.275, "paw_r"), (b + 0.010, "hock_r")):
        m.add(U(*[cap((wide + dx * r, 0.075, z), (wide + dx * r, 0.022, z - 0.035), 0.030 * r, 0.024 * r) for dx in (-0.022, 0.022)]) & above(0.0), DRK, j, 0.0085, 200, mirror=True)
    if shag:
        sk = [lock([(wide + 0.05 * math.sin(a) * r, h - 0.10, z + 0.09 * math.cos(a) * r), (wide + 0.075 * math.sin(a) * r, h * 0.62, z + 0.10 * math.cos(a) * r), (wide + 0.055 * math.sin(a) * r, h * 0.36, z + 0.07 * math.cos(a) * r)], [0.05, 0.045, 0.004], 0.5, (math.sin(a), 0, math.cos(a)), 8) for z, n in ((-0.26, 8), (b + 0.02, 8)) for a in np.linspace(0, math.tau, n, endpoint=False)]
        m.add(U(*sk[:8], k=0.008), SHAG, "fore_r", 0.0140, 520, mirror=True)
        m.add(U(*sk[8:], k=0.008), SHAG, "hind_r", 0.0140, 520, mirror=True)


def goat():
    """About knee-high to a horse, and it knows something about you."""
    h, back, wide = 0.58, 0.44, 0.125
    m = Model("goat", bones(h, back, 0.30, wide))
    trunk = U(ell((0, 0.68, -0.18), (0.195, 0.215, 0.240)), ell((0, 0.665, 0.10), (0.215, 0.225, 0.290)), ell((0, 0.69, 0.30), (0.180, 0.200, 0.190)), k=0.10)
    neck = lock([(0, 0.76, -0.26), (0, 0.90, -0.38), (0, 1.00, -0.45)], [0.150, 0.110, 0.095], n=10)
    nk = lambda p: (lambda t: {"head": t, "body": 1 - t})(sm(-0.30, -0.44, p[:, 2]) * sm(0.70, 0.90, p[:, 1]))
    m.add(fur(U(trunk, neck, k=0.08), 0.009, 48), COAT, nk, 0.0150, 1700, tone=tone(0.80, 1.06, 0.45, 0.95))
    # A fringe of shag along the belly, where the burrs live.
    fr = [lock([(s * 0.17, 0.56, z), (s * 0.20, 0.47, z + 0.01), (s * 0.15, 0.36 + 0.02 * (k % 3), z + 0.02)], [0.045, 0.045, 0.004], 0.5, (s, 0, 0), 8) for s in (1, -1) for k, z in enumerate(np.linspace(-0.26, 0.36, 9))]
    m.add(U(*fr, k=0.008), SHAG, "body", 0.0140, 1300, tone=clumps(fr, 0.12, 4, 0.98))
    sk = U(ell((0, 1.045, -0.50), (0.098, 0.100, 0.115)), lock([(0, 1.02, -0.55), (0, 0.975, -0.68), (0, 0.945, -0.75)], [0.080, 0.064, 0.054], n=8), k=0.05)
    m.add(both(sk, above(0.945, (0, 0.10))), COAT, "head", 0.0105, 700, tone=tone(0.92, 1.05, 0.9, 1.1))
    m.add(both(sk.grow(0.006), F(lambda p: p[:, 2] + 0.665)) & above(0.940, (0, 0.10)), PALE, "head", 0.0095, 320)
    m.add(both(lock([(0, 0.955, -0.55), (0, 0.920, -0.66), (0, 0.905, -0.725)], [0.056, 0.046, 0.034], 0.8, (0, 1, 0), 8), below(0.955, (0, 0.10))), PALE, "jaw", 0.0100, 240)
    m.add(lock([(0, 0.895, -0.665), (0.01, 0.82, -0.675), (-0.01, 0.73, -0.655)], [0.034, 0.036, 0.003], n=9), SHAG, "jaw", 0.0095, 180)
    m.add(U(ell((0.022, 0.955, -0.800), (0.014, 0.011, 0.010)), ell((-0.022, 0.955, -0.800), (0.014, 0.011, 0.010))), DRK, "head", 0.0060, 90)
    m.add(lock([(0.075, 1.085, -0.480), (0.165, 1.075, -0.470), (0.235, 1.005, -0.475)], [0.036, 0.042, 0.006], 0.45, (0, 0.5, -1), 9), COAT, "head", 0.0090, 200, mirror=True, tone=flat(0.9))
    m.add(lock([(0.042, 1.125, -0.490), (0.060, 1.215, -0.455), (0.075, 1.275, -0.370), (0.080, 1.285, -0.290)], [0.032, 0.028, 0.020, 0.005], n=12), HORN, "head", 0.0090, 260, mirror=True, tone=tone(0.80, 1.12, 1.12, 1.28))
    eyeball(m, (0.072, 1.060, -0.585), 0.033, "head", (0.72, 0.05, -1), "s", 0.24, 0, 4, vox=0.0045)
    legs(m, h, back, wide, 0.86, False)
    tl = lock([(0, 0.80, 0.44), (0, 0.90, 0.52), (0, 0.97, 0.55)], [0.034, 0.045, 0.005], n=10)
    m.add(tl, SHAG, lambda p: (lambda t: {"tail2": t, "tail": 1 - t})(sm(0.84, 0.92, p[:, 1])), 0.0110, 160)
    m.bake(reach=0.35).save()


def curl(s, n=22, r0=0.30, x0=0.115, wide=0.30):
    """A ram's horn: out, back, down and round to the front again."""
    pts = []
    for t in np.linspace(0, 1, n):
        a = math.radians(-35 + 395 * t)
        r = r0 * (1.0 - 0.50 * t)
        pts.append((s * (x0 + wide * t ** 0.85), 1.22 + math.cos(a) * r - r0 * 0.55, -0.40 + math.sin(a) * r + 0.10))
    return pts


def laird():
    """The Laird. All of this is his."""
    h, back, wide = 0.60, 0.50, 0.190
    m = Model("laird", bones(h, back, 0.34, wide))
    trunk = U(ell((0, 0.80, -0.22), (0.330, 0.350, 0.330)), ell((0, 0.76, 0.12), (0.290, 0.290, 0.340)), ell((0, 0.74, 0.34), (0.245, 0.250, 0.220)), k=0.12)
    neck = lock([(0, 0.92, -0.30), (0, 1.02, -0.42), (0, 1.08, -0.48)], [0.270, 0.215, 0.170], n=10)
    nk = lambda p: (lambda t: {"head": t, "body": 1 - t})(sm(-0.36, -0.52, p[:, 2]) * sm(0.78, 0.98, p[:, 1]))
    m.add(fur(U(trunk, neck, k=0.09), 0.012, 40), COAT, nk, 0.0180, 2600, tone=tone(0.78, 1.06, 0.45, 1.10))
    # A mane you could lose a boot in: wool first, then the locks hanging out of it.
    coat = U(trunk, neck, k=0.09)
    wool = both(coat.grow(0.042).plus(lambda p: -0.016 * np.abs(np.sin(p[:, 0] * 34 + 2 * np.sin(p[:, 1] * 19)) * np.sin(p[:, 1] * 31 + p[:, 2] * 27))), F(lambda p: np.maximum(p[:, 2] + 0.02 + 0.05 * np.sin(p[:, 1] * 22) + 0.03 * np.sin(p[:, 0] * 31), -0.54 - p[:, 2])))
    m.add(wool, SHAG, nk, 0.0165, 2400, tone=tone(0.72, 1.02, 0.5, 1.15))
    mane = []
    for r, (zc, yc, rx, ry, ln, n) in enumerate(((-0.46, 1.02, 0.20, 0.21, 0.24, 13), (-0.34, 0.92, 0.29, 0.31, 0.28, 17), (-0.18, 0.84, 0.335, 0.350, 0.30, 19))):
        for k in range(n):
            a = k * math.tau / n + r * 0.2
            o = np.array([math.sin(a), math.cos(a), 0])
            q = np.array([math.sin(a) * rx, yc + math.cos(a) * ry, zc])
            hang = 0.12 * max(-math.cos(a), 0)
            mane.append(lock([tuple(q - o * 0.02), tuple(q + o * 0.050 + (0, -hang * 0.4, ln * 0.45)), tuple(q + o * 0.030 + (0, -hang - 0.03, ln))], [0.056, 0.082, 0.006], 0.5, tuple(o), 8))
    m.add(U(*mane, k=0.016), SHAG, nk, 0.0160, 4200, tone=clumps(mane, 0.14, 6, 0.98), crease=50)
    fr = [lock([(s * 0.24, 0.62, z), (s * 0.28, 0.48, z + 0.01), (s * 0.21, 0.28 + 0.03 * (k % 3), z + 0.02)], [0.060, 0.062, 0.005], 0.5, (s, 0, 0), 8) for s in (1, -1) for k, z in enumerate(np.linspace(-0.28, 0.44, 10))]
    m.add(U(*fr, k=0.010), SHAG, "body", 0.0170, 1700, tone=clumps(fr, 0.12, 9, 0.94))
    # Moss, on the north side of him.
    g = np.random.default_rng(9)
    ms = [ell((-0.04 + 0.16 * g.uniform(-1, 1), 1.0, 0.06 + 0.085 * k), (0.07 + 0.05 * g.random(), 0.30, 0.055 + 0.03 * g.random())) for k in range(6)]
    m.add(both(both(trunk.grow(0.020).plus(lambda p: 0.007 * np.sin(p[:, 0] * 70) * np.sin(p[:, 2] * 63)), U(*ms, k=0.03)), above(0.90)), MOSS, "body", 0.0140, 520)
    # The sash, and the badge that says it's his.
    n = _n(np.array((0.75, 0.55, 0.36)))
    band_ = both(U(trunk, k=0.0).grow(0.060), strip(n, float(n @ np.array((0.02, 0.80, 0.02))), 0.085))
    m.add(cut(band_, trunk.grow(0.030)), SASH, "body", 0.0140, 1100, tone=lambda p: 0.86 + 0.22 * (np.sin(p @ np.array((38, 10, -30))) > 0.2) + 0.12 * (np.sin(p @ np.array((-22, 40, 26))) > 0.5))
    m.add(cyl((0.18, 1.08, -0.42), 0.070, 0.020, 0.008, "z").rot((28, 24, 0), (0.18, 1.08, -0.42)), BRS, "body", 0.0100, 240)
    # Head.
    sk = U(ell((0, 1.085, -0.60), (0.155, 0.160, 0.165)), lock([(0, 1.05, -0.66), (0, 0.985, -0.82), (0, 0.950, -0.90)], [0.128, 0.105, 0.088], n=8), k=0.06)
    m.add(both(sk, above(0.955, (0, 0.10))), COAT, "head", 0.0125, 900, tone=tone(0.90, 1.06, 0.92, 1.2))
    m.add(both(sk.grow(0.008), F(lambda p: p[:, 2] + 0.805)) & above(0.950, (0, 0.10)), PALE, "head", 0.0110, 380)
    m.add(both(lock([(0, 0.965, -0.64), (0, 0.920, -0.78), (0, 0.900, -0.86)], [0.092, 0.076, 0.056], 0.8, (0, 1, 0), 8), below(0.965, (0, 0.10))), PALE, "jaw", 0.0110, 300)
    bd = [lock([(x, 0.885, -0.79 + z), (x * 1.3, 0.72, -0.80 + z), (x * 0.6, 0.53 + 0.05 * abs(x) * 10, -0.76 + z)], [0.044, 0.052, 0.004], n=9) for x, z in ((0, -0.02), (0.045, 0.01), (-0.045, 0.01), (0.0, 0.05))]
    m.add(U(*bd, k=0.01), SHAG, "jaw", 0.0120, 620)
    m.add(U(ell((0.034, 0.965, -0.978), (0.021, 0.016, 0.014)), ell((-0.034, 0.965, -0.978), (0.021, 0.016, 0.014))), DRK, "head", 0.0075, 100)
    m.add(lock([(0.045, 1.245, -0.68), (0.095, 1.235, -0.725), (0.150, 1.185, -0.715)], [0.030, 0.036, 0.018], n=8), SHAG, "head", 0.0100, 200, mirror=True, tone=flat(0.85))
    w = lambda p: 0.86 + 0.24 * (0.5 + 0.5 * np.sin(np.arctan2(p[:, 2] + 0.30, p[:, 1] - 1.05) * 24 + p[:, 0] * 14))
    rs = [0.108, 0.106, 0.100, 0.090, 0.076, 0.058, 0.036, 0.012]
    m.add(lock(curl(1), rs, n=34).plus(lambda p: 0.007 * np.sin(np.arctan2(p[:, 2] + 0.30, p[:, 1] - 1.05) * 24 + p[:, 0] * 14)), HORN, "head", 0.0135, 1700, mirror=True, tone=w)
    m.add(ell((0, 1.235, -0.575), (0.105, 0.050, 0.095)), HORN, "head", 0.0130, 220, tone=flat(0.9))
    eyeball(m, (0.112, 1.095, -0.735), 0.045, "head", (0.55, -0.02, -1), "s", 0.46, 0, -20, vox=0.0055)
    legs(m, h, back, wide, 1.42, True)
    tl = lock([(0, 0.88, 0.50), (0, 0.95, 0.60), (0, 0.92, 0.70)], [0.060, 0.080, 0.006], n=10)
    m.add(tl, SHAG, lambda p: (lambda t: {"tail2": t, "tail": 1 - t})(sm(0.56, 0.66, p[:, 2])), 0.0130, 220)
    m.bake(reach=0.45).save()


CAST = (goat, laird)

if __name__ == "__main__":
    bpy.ops.wm.read_factory_settings(use_empty=True)
    for name in sys.argv[sys.argv.index("--only") + 1].split(",") if "--only" in sys.argv else [f.__name__ for f in CAST]:
        globals()[name]()
    print("GOATS DONE")
