# The Attic: Mothilda, who lives there. The small ones are the same, only small. Everything faces -z.
# Slots: 0 fluff, 1 pale fluff, 2 wing, 3 wing band, 4 eyespot, 5 eyespot middle, 6 leg, 7 eye (lit), 8 feeler, 9 hind wing, 10 dark, 11 scarf, 15 white.
#   blender -b --python make_attic.py
import os
import sys

sys.path.append(os.path.dirname(os.path.abspath(__file__)))
from make_people import *
from make_beasts import flat, tone
from make_frost import fur
from sdfkit import _n

FLUFF, PALE, WING, BAND, SPOT, MID, LEG, EYE_, FEEL, HIND, DRK, KNIT = range(12)


def plate(shape, top, thick):
    """A sheet lying in x, z with a bit of a bow in it."""
    return F(lambda p: np.maximum(np.abs(p[:, 1] - top(p[:, 0], p[:, 2])) - thick, shape(p[:, 0], p[:, 2])))


def lobe(x, z, cx, cz, rx, rz, turn=0.0):
    c, s = math.cos(turn), math.sin(turn)
    u, v = (x - cx) * c + (z - cz) * s, -(x - cx) * s + (z - cz) * c
    k = np.sqrt((u / rx) ** 2 + (v / rz) ** 2)
    return (k - 1.0) * min(rx, rz)


def soft(a, b, k):
    h = np.clip(0.5 + 0.5 * (b - a) / k, 0, 1)
    return b * (1 - h) + a * h - k * h * (1 - h)


def mothilda():
    J = {"body": (None, (0, 0, 0)), "head": ("body", (0, 0.10, -0.44)), "tail": ("body", (0, -0.02, 0.34))}
    for s, x in (("r", 1), ("l", -1)):
        J["fore_" + s] = ("body", (x * 0.24, 0.20, -0.12))
        J["hind_" + s] = ("body", (x * 0.22, 0.14, 0.14))
        J["feel_" + s] = ("head", (x * 0.10, 0.30, -0.66))
    m = Model("mothilda", J)
    # A powder puff with a face on it, and a long soft tail end in rings.
    thorax = U(ell((0, 0.04, -0.06), (0.36, 0.33, 0.40)), ell((0, 0.16, -0.26), (0.38, 0.27, 0.26)), k=0.12)
    m.add(fur(thorax, 0.030, 19), PALE, "body", 0.0175, 3000, tone=tone(0.80, 1.06, -0.25, 0.4))
    end = U(*[ell((0, -0.02 - 0.012 * k * k, 0.34 + 0.155 * k), (0.285 - 0.028 * k, 0.265 - 0.026 * k, 0.135)) for k in range(6)], k=0.03)
    drop = lambda p: (lambda t: {"tail": t, "body": 1 - t})(sm(0.22, 0.44, p[:, 2]))
    m.add(fur(end, 0.012, 34), FLUFF, drop, 0.0165, 1900, tone=lambda p: 0.86 + 0.20 * (np.sin((p[:, 2] - 0.34) / 0.155 * math.tau + 1.4) > 0.1))
    m.add(fur(ell((0, -0.36, 1.18), (0.15, 0.13, 0.15)), 0.026, 24), PALE, "tail", 0.0145, 620)
    skull = U(ell((0, 0.12, -0.56), (0.245, 0.225, 0.205)), ell((0, 0.02, -0.68), (0.130, 0.105, 0.100)), k=0.07)
    m.add(fur(skull, 0.014, 34), FLUFF, "head", 0.0135, 1500, tone=tone(0.84, 1.08, -0.05, 0.32))
    # Two very large, very hopeful eyes.
    for s in (1, -1):
        c = np.array((s * 0.165, 0.155, -0.690))
        m.add(ell(tuple(c), (0.118, 0.128, 0.100)), DRK, "head", 0.0100, 560)
        m.add(ell(tuple(c + (s * 0.018, 0.045, -0.078)), (0.040, 0.044, 0.026)), EYE_, "head", 0.0062, 220)
        m.add(ell(tuple(c + (-s * 0.034, -0.040, -0.080)), (0.018, 0.020, 0.016)), EYE_, "head", 0.0052, 110)
    m.add(lock([(0, 0.020, -0.775), (0, -0.030, -0.830), (0, -0.095, -0.815), (0, -0.120, -0.765), (0, -0.092, -0.735), (0, -0.070, -0.762)], [0.020, 0.019, 0.018, 0.016, 0.013, 0.006], n=20), LEG, "head", 0.0072, 300)
    # Feelers like two good feathers.
    ribs = []
    spine = [np.array(q) for q in ((0.105, 0.300, -0.660), (0.185, 0.500, -0.770), (0.330, 0.690, -0.840), (0.520, 0.800, -0.830))]
    P = spline([tuple(q) for q in spine], 15)
    for i in range(2, 15):
        q, d = np.array(P[i]), _n(np.array(P[min(i + 1, 14)]) - np.array(P[i - 1]))
        side = _n(np.cross(d, (0.25, 0.35, -1)))
        L = 0.165 * math.sin((i - 0.6) / 14.4 * math.pi) ** 0.7
        for s in (1, -1):
            ribs.append(lock([tuple(q), tuple(q + side * s * L * 0.55 + d * 0.035), tuple(q + side * s * L + d * 0.095)], [0.012, 0.011, 0.004], n=6))
    m.add(U(lock([tuple(q) for q in spine], [0.026, 0.021, 0.017, 0.007], n=18), *ribs, k=0.004), FEEL, "feel_r", 0.0082, 1700, mirror=True)
    # Wings. The front pair's a yard and a half each, and she's kept them nice.
    hem = lambda x, z: 0.018 * np.cos(np.arctan2(z + 0.12, x - 0.2) * 23)
    fs = lambda x, z: soft(soft(lobe(x, z, 0.92, -0.30, 0.86, 0.36, -0.22), lobe(x, z, 1.52, -0.36, 0.42, 0.46, 0.35), 0.18), lobe(x, z, 0.42, -0.10, 0.34, 0.20), 0.10) + hem(x, z)
    ft = lambda x, z: 0.20 + 0.10 * np.clip(x - 0.24, 0, 2) - 0.055 * np.clip(x - 0.24, 0, 2) ** 2 + 0.012 * np.cos(np.arctan2(z + 0.12, x - 0.2) * 23) * np.clip(x - 0.4, 0, 1)
    m.add(plate(fs, ft, 0.0130), WING, "fore_r", 0.0165, 2500, mirror=True, tone=lambda p: 0.80 + 0.28 * sm(0.3, 1.6, p[:, 0]) + 0.05 * np.sin(np.arctan2(p[:, 2] + 0.12, p[:, 0] - 0.2) * 23))
    rim = lambda x, z: np.maximum(fs(x, z) + 0.004, -(fs(x, z) + 0.088))
    m.add(plate(rim, ft, 0.0170), BAND, "fore_r", 0.0150, 1500, mirror=True)
    m.add(plate(lambda x, z: np.maximum(np.abs(np.hypot(x - 0.24, z + 0.12) - 0.66 - 0.03 * np.cos(np.arctan2(z + 0.12, x - 0.24) * 11)) - 0.035, fs(x, z) + 0.05), ft, 0.0165), BAND, "fore_r", 0.0140, 620, mirror=True, tone=flat(0.9))
    for r, slot, up in ((0.225, SPOT, 0.0190), (0.135, DRK, 0.0225), (0.085, MID, 0.0255)):
        m.add(plate(lambda x, z, r=r: np.hypot(x - 1.42, (z + 0.36) * 1.06) - r, ft, up), slot, "fore_r", 0.0105, 620 if r > 0.2 else 360, mirror=True)
    m.add(plate(lambda x, z: np.hypot(x - 1.46, z + 0.40) - 0.026, ft, 0.0285), EYE_, "fore_r", 0.0068, 120, mirror=True)
    hs = lambda x, z: soft(lobe(x, z, 0.70, 0.42, 0.62, 0.42, 0.42), lobe(x, z, 0.98, 0.86, 0.28, 0.40, -0.35), 0.16) + 0.015 * np.cos(np.arctan2(z - 0.14, x - 0.2) * 19)
    ht = lambda x, z: 0.13 + 0.03 * np.clip(x - 0.2, 0, 2) - 0.075 * np.clip(z - 0.2, 0, 2) ** 2
    m.add(plate(hs, ht, 0.0125), HIND, "hind_r", 0.0165, 1700, mirror=True, tone=lambda p: 0.84 + 0.24 * sm(0.3, 1.2, p[:, 0] + p[:, 2] * 0.5))
    m.add(plate(lambda x, z: np.maximum(hs(x, z) + 0.004, -(hs(x, z) + 0.075)), ht, 0.0165), BAND, "hind_r", 0.0150, 1100, mirror=True, tone=flat(0.86))
    for r, slot, up in ((0.130, SPOT, 0.0185), (0.070, DRK, 0.0220)):
        m.add(plate(lambda x, z, r=r: np.hypot(x - 0.95, z - 0.74) - r, ht, up), slot, "hind_r", 0.0100, 320, mirror=True)
    # Six legs in odd socks, tucked up.
    legs_ = []
    for k, z in enumerate((-0.26, -0.06, 0.14)):
        legs_.append(lock([(0.18, -0.16, z), (0.33, -0.24, z - 0.05 + 0.05 * k), (0.30, -0.42, z - 0.10 + 0.08 * k), (0.36, -0.50, z - 0.14 + 0.10 * k)], [0.038, 0.030, 0.024, 0.012], n=12))
    m.add(U(*legs_), LEG, "body", 0.0100, 900, mirror=True)
    # What's left of somebody's jumper.
    coll = tor((0, 0.09, -0.415), 0.262, 0.062, "z", (8, 0, 0), (1.0, 0.92))
    m.add(coll.plus(lambda p: -0.008 * np.sin(np.arctan2(p[:, 0], p[:, 1] - 0.09) * 34)), KNIT, "body", 0.0125, 1500, tone=lambda p: 0.86 + 0.24 * (np.sin(np.arctan2(p[:, 0], p[:, 1] - 0.09) * 8) > 0.0))
    m.add(lock([(0.10, -0.170, -0.46), (0.14, -0.33, -0.47), (0.10, -0.47, -0.44), (0.13, -0.62, -0.43)], [0.050, 0.046, 0.034, 0.012], 0.45, (0, 0, -1), 14).plus(lambda p: -0.005 * np.sin(p[:, 1] * 90)), KNIT, "body", 0.0100, 420)
    m.bake(reach=0.35).save()


if __name__ == "__main__":
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mothilda()
    print("ATTIC DONE")
