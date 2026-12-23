# Muckle's Mine: the mole who's in charge of it, down to the waist, since nobody's seen the rest.
# Slots: 0 fur, 1 pink, 2 whisker, 3 claw, 4 nose (lit), 5 lamp (lit), 6 hat, 7 waistcoat, 8 brass, 9 tie, 10 dark, 11 shirt.
import os
import sys

sys.path.append(os.path.dirname(os.path.abspath(__file__)))
from make_people import *
from make_beasts import eyeball, flat, tone
from make_frost import fur
from sdfkit import _n

FUR, PNK, WHK, CLAW, NOSE, LAMP, HAT, VEST, BRS, TIE, DRK, SHIRT = range(12)


def undermanager():
    J = {"body": (None, (0, 0.30, 0.05)), "head": ("body", (0, 1.24, -0.16)), "jaw": ("head", (0, 1.14, -0.40))}
    for s, x in (("r", 1), ("l", -1)):
        J["arm_" + s] = ("body", (x * 0.50, 1.02, -0.06))
        J["hand_" + s] = ("arm_" + s, (x * 0.86, 0.58, -0.42))
    m = Model("undermanager", J)
    trunk = U(ell((0, 0.42, 0.06), (0.62, 0.62, 0.54)), ell((0, 0.96, 0.02), (0.49, 0.44, 0.42)), k=0.18)
    neck = U(ell((0, 1.20, -0.10), (0.36, 0.26, 0.34)))
    nk = lambda p: (lambda t: {"head": t, "body": 1 - t})(sm(1.12, 1.32, p[:, 1]))
    m.add(fur(U(trunk, neck, k=0.12), 0.012, 34) & above(-0.10), FUR, nk, 0.0240, 2600, tone=tone(0.74, 1.05, 0.2, 1.3))
    # Dressed for the office. It doesn't quite meet in the middle.
    shirt = both(trunk.grow(0.016), F(lambda p: np.maximum(np.maximum(p[:, 2] + 0.10, np.abs(p[:, 0]) - 0.20), np.abs(p[:, 1] - 0.68) - 0.46)))
    m.add(shirt, SHIRT, "body", 0.0185, 900)
    gape = lambda p: 0.085 + 0.12 * np.clip(p[:, 1] - 0.55, 0, 1) ** 1.2 + 0.06 * np.clip(0.30 - p[:, 1], 0, 1)
    vest = both(trunk.grow(0.044), F(lambda p: np.maximum(np.maximum(gape(p) - np.where(p[:, 2] < 0.1, np.abs(p[:, 0]), 9.0), p[:, 1] - 1.12 + 0.55 * np.clip(np.abs(p[:, 0]) - 0.26, 0, 1)), 0.02 - p[:, 1])))
    m.add(cut(vest, trunk.grow(0.012)), VEST, "body", 0.0200, 2200, tone=lambda p: 0.90 + 0.16 * (np.sin(p[:, 0] * 58 + 0.6 * np.sin(p[:, 1] * 9)) > 0.72), crease=40)
    for y in (0.30, 0.46, 0.62):
        m.add(cyl((0.125, y, -0.545 + 0.05 * abs(y - 0.46)), 0.036, 0.014, 0.006, "z"), BRS, "body", 0.0100, 120)
    m.add(U(lock([(0, 1.03, -0.42), (0.02, 0.86, -0.50), (-0.01, 0.62, -0.565)], [0.045, 0.062, 0.030], 0.35, (0, 0, -1), 10), ell((0, 1.045, -0.425), (0.052, 0.040, 0.040)), k=0.012), TIE, "body", 0.0120, 420)
    chain = lock([(0.16, 0.50, -0.565), (0.30, 0.42, -0.560), (0.42, 0.50, -0.470)], [0.014, 0.014, 0.014], n=12)
    m.add(chain.plus(lambda p: 0.005 * np.sin(p[:, 0] * 160)), BRS, "body", 0.0080, 260)
    # Head: all snout, and at the end of the snout, that.
    sk = U(ell((0, 1.40, -0.20), (0.32, 0.29, 0.33)), lock([(0, 1.36, -0.40), (0, 1.29, -0.62), (0, 1.27, -0.80)], [0.235, 0.155, 0.095], n=10), k=0.10)
    m.add(fur(both(sk, above(1.20, (0, 0.10))), 0.008, 44), FUR, "head", 0.0180, 1700, tone=tone(0.84, 1.08, 1.15, 1.6))
    m.add(both(lock([(0, 1.215, -0.34), (0, 1.185, -0.52), (0, 1.190, -0.66)], [0.150, 0.110, 0.060], 0.7, (0, 1, 0), 9), below(1.215, (0, 0.10))), PNK, "jaw", 0.0150, 420)
    th = [cap((x, 1.235, -0.665), (x * 1.1, 1.150, -0.690), 0.026, 0.017) for x in (-0.030, 0.030)]
    m.add(U(*th), SHIRT, "head", 0.0090, 180)
    rays = []
    for k in range(14):
        a = (k + 0.5) * math.tau / 14
        d = np.array([math.cos(a), math.sin(a), 0])
        c0 = np.array([0, 1.272, -0.865])
        rays.append(lock([tuple(c0 + d * 0.030), tuple(c0 + d * 0.105 + (0, 0, -0.035)), tuple(c0 + d * (0.165 + 0.02 * (k % 2)) + (0, 0, -0.005))], [0.030, 0.026, 0.014], n=8))
    m.add(U(ell((0, 1.272, -0.865), (0.062, 0.062, 0.045)), *rays, k=0.014), NOSE, "head", 0.0100, 1300, tone=flat(1.0))
    m.add(U(ell((0.024, 1.280, -0.908), (0.014, 0.018, 0.010)), ell((-0.024, 1.280, -0.908), (0.014, 0.018, 0.010))), DRK, "head", 0.0070, 90)
    wk = [lock([(s * 0.07, 1.265, -0.70), (s * (0.20 + 0.03 * k), 1.235 - 0.03 * k, -0.71 + 0.02 * k), (s * (0.34 + 0.02 * k), 1.12 - 0.05 * k, -0.62 + 0.03 * k)], [0.032, 0.036, 0.004], 0.6, (0, 0, -1), 9) for s in (1, -1) for k in range(3)]
    m.add(U(*wk, k=0.010), WHK, "head", 0.0120, 820)
    eyeball(m, (0.135, 1.455, -0.445), 0.040, "head", (0.35, 0.0, -1), "o", 0.34, FUR, -8, vox=0.0055)
    for s in (1, -1):
        m.add(cut(cyl((s * 0.135, 1.455, -0.500), 0.088, 0.012, 0.005, "z"), cyl((s * 0.135, 1.455, -0.500), 0.072, 0.05, 0.0, "z")), BRS, "head", 0.0075, 320)
    m.add(cap((-0.055, 1.475, -0.505), (0.055, 1.475, -0.505), 0.010), BRS, "head", 0.0065, 80)
    # Hat, and the light on it. Regulation.
    dome = both(ell((0, 1.545, -0.17), (0.335, 0.265, 0.355)), above(1.555, (0, -0.10)))
    brim = both(ell((0, 1.565, -0.21), (0.430, 0.045, 0.470)), F(lambda p: -(np.hypot(p[:, 0], p[:, 2] + 0.17) - 0.20)))
    ridge = both(ell((0, 1.560, -0.17), (0.050, 0.285, 0.372)), above(1.57, (0, -0.10)))
    m.add(U(dome, brim, ridge, k=0.02), HAT, "head", 0.0165, 1500, tone=tone(0.86, 1.08, 1.5, 1.8))
    m.add(cut(cyl((0, 1.695, -0.500), 0.096, 0.050, 0.012, "z"), cyl((0, 1.695, -0.560), 0.074, 0.045, 0.0, "z")), BRS, "head", 0.0100, 420)
    m.add(ell((0, 1.695, -0.530), (0.074, 0.074, 0.034)), LAMP, "head", 0.0100, 260, tone=flat(1.0))
    # Arms like a pair of coal scuttles.
    a1 = U(ell((0.50, 1.00, -0.05), (0.215, 0.235, 0.215)), cap((0.56, 0.96, -0.10), (0.86, 0.62, -0.40), 0.180, 0.140), k=0.05)
    m.add(fur(a1, 0.010, 40), FUR, "arm_r", 0.0190, 900, mirror=True)
    m.add(cut(cap((0.72, 0.78, -0.26), (0.80, 0.69, -0.34), 0.185), cap((0.5, 1.03, -0.05), (1.0, 0.46, -0.54), 0.150)), SHIRT, "arm_r", 0.0150, 360, mirror=True)
    pad = U(ell((0.90, 0.50, -0.55), (0.235, 0.120, 0.250)), cap((0.86, 0.60, -0.42), (0.89, 0.53, -0.50), 0.130), k=0.05)
    m.add(pad, PNK, "hand_r", 0.0160, 640, mirror=True)
    cl = []
    for k in range(5):
        a = math.radians(-50 + 25 * k)
        d = np.array([math.sin(a), 0, -math.cos(a)])
        b = np.array([0.90, 0.500, -0.55]) + d * (0.20, 0, 0.22)
        cl.append(lock([tuple(b), tuple(b + d * 0.16 + (0, 0.035, 0)), tuple(b + d * 0.31 + (0, -0.055, 0))], [0.052, 0.042, 0.006], 0.65, (0, 1, 0), 10))
    m.add(U(*cl), CLAW, "hand_r", 0.0110, 900, mirror=True, tone=tone(0.86, 1.10, 0.42, 0.56))
    m.bake(reach=0.45).save()


if __name__ == "__main__":
    bpy.ops.wm.read_factory_settings(use_empty=True)
    undermanager()
    print("MINE DONE")
