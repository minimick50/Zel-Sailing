# Who lives on the reef. Everything faces -z, and is about a metre long to start with.
# Slots: 0 skin, 1 belly, 2 pattern, 3 shell or fins, 4 accent, 7 eye (lit), 10 dark.
#   blender -b --python make_reef_beasts.py -- --only turtle,ray
import os
import sys

sys.path.append(os.path.dirname(os.path.abspath(__file__)))
from make_people import *
from make_beasts import flat, tone
from make_attic import plate, soft, lobe
from sdfkit import _n

SKIN_, PALE, MARK, SHELL, ACC, _5, _6, SHINE, _8, _9, DRK = range(11)


def eye(m, c, r, bone, out, slot=None):
    """A round dark eye with a light in it, looking out along `out`."""
    c, o = np.array(c, float), _n(np.array(out, float))
    if slot is not None:
        m.add(ell(tuple(c - o * r * 0.42), (r * 1.20,) * 3), slot, bone, max(r * 0.12, 0.004), 220, mirror=True)
    m.add(ell(tuple(c), (r,) * 3), DRK, bone, max(r * 0.12, 0.004), 200, mirror=True)
    m.add(ell(tuple(c + o * r * 0.78 + np.array((0, r * 0.38, -r * 0.10))), (r * 0.34,) * 3), SHINE, bone, max(r * 0.07, 0.003), 80, mirror=True)


def turtle():
    J = {"body": (None, (0, 0, 0)), "head": ("body", (0, 0.02, -0.42))}
    for s, x in (("r", 1), ("l", -1)):
        J["fore_" + s] = ("body", (x * 0.30, 0.0, -0.26))
        J["hind_" + s] = ("body", (x * 0.24, -0.02, 0.34))
    m = Model("turtle", J)
    top = both(ell((0, -0.02, 0.02), (0.41, 0.25, 0.50)), above(-0.02))
    scute = lambda p: 0.012 * np.minimum(np.abs(np.sin(p[:, 2] * 7.4 + 0.5)), 1.0) * (np.abs(p[:, 0]) < 0.20) + 0.010 * np.abs(np.sin(p[:, 2] * 8.8 + p[:, 0] * 3)) * (np.abs(p[:, 0]) >= 0.20)
    m.add(top.plus(lambda p: -scute(p)), SHELL, "body", 0.0125, 1500, tone=lambda p: 0.78 + 0.34 * np.clip(scute(p) / 0.012, 0, 1))
    m.add(both(ell((0, -0.02, 0.02), (0.445, 0.075, 0.535)), above(-0.085)), MARK, "body", 0.0125, 700)
    m.add(both(ell((0, -0.02, 0.02), (0.38, 0.13, 0.46)), below(-0.02)), PALE, "body", 0.0140, 500)
    neck = U(cap((0, -0.02, -0.38), (0, 0.03, -0.56), 0.095, 0.085), ell((0, 0.05, -0.66), (0.105, 0.095, 0.135)), k=0.05)
    m.add(neck, SKIN_, lambda p: (lambda t: {"head": t, "body": 1 - t})(sm(-0.38, -0.48, p[:, 2])), 0.0100, 900, tone=lambda p: 0.86 + 0.20 * (np.sin(p[:, 0] * 46) * np.sin(p[:, 2] * 40 + 1) > 0.2))
    m.add(lock([(0, 0.055, -0.745), (0, 0.035, -0.805), (0, 0.000, -0.800)], [0.050, 0.032, 0.006], 0.8, (1, 0, 0), 8), MARK, "head", 0.0070, 160)
    eye(m, (0.082, 0.085, -0.700), 0.033, "head", (0.8, 0.25, -0.5))
    f = lock([(0.27, -0.01, -0.27), (0.50, 0.00, -0.38), (0.74, -0.03, -0.30), (0.93, -0.06, -0.06)], [0.080, 0.105, 0.088, 0.018], 0.26, (0, 1, 0), 16)
    m.add(f, SKIN_, "fore_r", 0.0100, 760, mirror=True, tone=lambda p: 0.84 + 0.22 * (np.sin(p[:, 0] * 38 + p[:, 2] * 12) * np.sin(p[:, 2] * 44) > 0.0))
    b = lock([(0.22, -0.03, 0.36), (0.36, -0.04, 0.50), (0.44, -0.06, 0.66)], [0.066, 0.082, 0.020], 0.30, (0, 1, 0), 12)
    m.add(b, SKIN_, "hind_r", 0.0095, 420, mirror=True, tone=flat(0.92))
    m.add(cap((0, -0.04, 0.50), (0, -0.05, 0.62), 0.040, 0.010), SKIN_, "body", 0.0085, 100)
    m.bake(reach=0.3).save()


def ray():
    """A manta. Three yards across once she's in the game."""
    J = {"body": (None, (0, 0, 0)), "tail": ("body", (0, 0.0, 0.40))}
    for s, x in (("r", 1), ("l", -1)):
        J["wing_" + s] = ("body", (x * 0.20, 0.0, 0.0))
        J["tip_" + s] = ("wing_" + s, (x * 0.68, 0.0, 0.05))
    m = Model("ray", J)
    # A kite with soft corners, thick down the middle.
    edge = lambda x, z: soft(soft(lobe(x, z, 0, 0.0, 0.36, 0.52), lobe(np.abs(x), z, 0.55, -0.02, 0.55, 0.30, -0.12), 0.22), lobe(np.abs(x), z, 1.02, 0.12, 0.26, 0.10, 0.55), 0.12)
    thick = lambda x, z: np.clip(-edge(x, z), 0, 0.3) * (0.42 * np.exp(-(x / 0.24) ** 2) + 0.10) + 0.010
    top = F(lambda p: np.maximum((np.abs(p[:, 1]) - thick(p[:, 0], p[:, 2])) * 0.8, edge(p[:, 0], p[:, 2])))
    hang = lambda p: (lambda w, t, s: {"wing_r": np.where(p[:, 0] > 0, w * (1 - t), 0), "tip_r": np.where(p[:, 0] > 0, w * t, 0), "wing_l": np.where(p[:, 0] <= 0, w * (1 - t), 0), "tip_l": np.where(p[:, 0] <= 0, w * t, 0), "body": 1 - w})(sm(0.12, 0.34, np.abs(p[:, 0])), sm(0.58, 0.82, np.abs(p[:, 0])), 0)
    m.add(both(top, above(-0.002)), SKIN_, hang, 0.0125, 2300, lo=(-1.35, -0.2, -0.7), hi=(1.35, 0.25, 0.7), tone=lambda p: 0.86 + 0.18 * sm(0.0, 0.10, p[:, 1]))
    m.add(both(top, below(0.002)), PALE, hang, 0.0125, 1500, lo=(-1.35, -0.25, -0.7), hi=(1.35, 0.2, 0.7))
    spots = U(*[ell((s * x, thick(np.array([x]), np.array([z]))[0], z), (r, 0.012, r * 1.2)) for s in (-1, 1) for x, z, r in ((0.16, -0.12, 0.050), (0.30, 0.02, 0.040), (0.22, 0.20, 0.034), (0.46, 0.06, 0.028), (0.10, 0.28, 0.026))])
    m.add(spots, MARK, hang, 0.0080, 700)
    for s in (1,):
        m.add(lock([(0.17, -0.01, -0.44), (0.20, -0.02, -0.58), (0.15, -0.05, -0.68)], [0.060, 0.050, 0.020], 0.45, (1, 0, 0), 10), SKIN_, "body", 0.0095, 260, mirror=True)
    m.add(ell((0, -0.03, -0.45), (0.13, 0.030, 0.06)), DRK, "body", 0.0095, 160)
    eye(m, (0.215, 0.025, -0.42), 0.034, "body", (1, 0.2, -0.4), SKIN_)
    m.add(lock([(0, 0.0, 0.40), (0, 0.01, 0.80), (0, 0.02, 1.25)], [0.032, 0.018, 0.004], n=12), SKIN_, "tail", 0.0080, 260, tone=flat(0.8))
    m.bake(reach=0.3).save()


def octopus():
    """All head and arms. The arms curl; the head's got opinions."""
    J = {"body": (None, (0, 0.10, 0)), "head": ("body", (0, 0.24, 0.02))}
    for k in range(8):
        a = (k + 0.5) * math.tau / 8
        J["a%d" % k] = ("body", (math.sin(a) * 0.16, 0.10, -math.cos(a) * 0.16))
        J["b%d" % k] = ("a%d" % k, (math.sin(a) * 0.44, 0.07, -math.cos(a) * 0.44))
    m = Model("octopus", J)
    bag = U(ell((0, 0.52, 0.12), (0.225, 0.27, 0.26), (-20, 0, 0)), ell((0, 0.26, 0.0), (0.190, 0.150, 0.180)), k=0.10)
    wart = lambda p: 0.010 * (np.sin(p[:, 0] * 34) * np.sin(p[:, 1] * 31 + 1) * np.sin(p[:, 2] * 33) > 0.35)
    m.add(bag.plus(lambda p: -wart(p)), SKIN_, "head", 0.0120, 1700, tone=lambda p: 0.84 + 0.16 * sm(0.2, 0.7, p[:, 1]) + 0.16 * (wart(p) > 0))
    for s in (1,):
        m.add(ell((0.125, 0.345, -0.120), (0.072, 0.078, 0.066)), SKIN_, "head", 0.0085, 260, mirror=True, tone=flat(1.12))
        m.add(ell((0.140, 0.352, -0.165), (0.042, 0.044, 0.034)), PALE, "head", 0.0065, 200, mirror=True)
        m.add(ell((0.142, 0.350, -0.192), (0.026, 0.010, 0.014)), DRK, "head", 0.0045, 120, mirror=True)
    m.add(cap((0.20, 0.24, 0.03), (0.26, 0.20, 0.0), 0.035, 0.030), MARK, "head", 0.0085, 160)
    for k in range(8):
        a = (k + 0.5) * math.tau / 8
        d, side = np.array((math.sin(a), 0, -math.cos(a))), np.array((math.cos(a), 0, math.sin(a)))
        w = 0.10 if k % 2 else -0.10
        pts = [d * 0.10 + (0, 0.16, 0), d * 0.30 + (0, 0.10, 0), d * 0.50 + side * w * 0.5 + (0, 0.05, 0), d * 0.72 + side * w + (0, 0.045, 0), d * 0.88 + side * w * 0.2 + (0, 0.10, 0), d * 0.84 - side * w * 0.6 + (0, 0.17, 0)]
        arm = lock([tuple(p) for p in pts], [0.082, 0.070, 0.054, 0.040, 0.026, 0.008], n=22)
        far = lambda p, k=k, d=d: (lambda t: {"a%d" % k: 1 - t, "b%d" % k: t})(sm(0.36, 0.54, p @ d))
        m.add(arm, SKIN_, far, 0.0100, 520, tone=lambda p: 0.88 + 0.14 * sm(0.02, 0.12, p[:, 1]))
        cups = U(*[ell(tuple(d * q + side * (w * 0.5 * sm(0.3, 0.6, np.array([q]))[0]) + (0, 0.022 + 0.035 * (0.5 - q) * (q < 0.5), 0)), (0.024, 0.014, 0.024)) for q in np.linspace(0.24, 0.68, 6)])
        m.add(cups, PALE, far, 0.0065, 240)
    m.bake(reach=0.3).save()


def seahorse():
    J = {"body": (None, (0, 0, 0)), "head": ("body", (0, 0.36, -0.02)), "tail": ("body", (0, -0.22, 0.02)), "fin": ("body", (0, 0.05, 0.13))}
    m = Model("seahorse", J)
    ribs = lambda p: 0.010 * np.abs(np.sin(p[:, 1] * 38))
    trunk = lock([(0, 0.36, 0.02), (0, 0.22, -0.02), (0, 0.04, -0.06), (0, -0.14, -0.01), (0, -0.26, 0.04)], [0.066, 0.092, 0.120, 0.086, 0.054], 0.82, (0, 0, 1), 16)
    m.add(trunk.plus(ribs), SKIN_, "body", 0.0095, 1100, tone=lambda p: 0.80 + 0.26 * (ribs(p) < 0.005))
    m.add(both(trunk.grow(0.004).plus(ribs), F(lambda p: p[:, 2] + 0.055 + 0.3 * np.abs(p[:, 0]))), PALE, "body", 0.0095, 420)
    tl = lock([(0, -0.24, 0.035), (0, -0.40, 0.07), (0, -0.53, 0.02), (0, -0.56, -0.09), (0, -0.48, -0.14), (0, -0.42, -0.09), (0, -0.45, -0.04)], [0.054, 0.042, 0.034, 0.028, 0.021, 0.015, 0.007], n=26)
    m.add(tl.plus(lambda p: 0.006 * np.abs(np.sin(p[:, 1] * 44 + p[:, 2] * 40))), SKIN_, lambda p: (lambda t: {"tail": t, "body": 1 - t})(sm(-0.20, -0.30, p[:, 1])), 0.0080, 760, tone=flat(0.94))
    skull = U(ell((0, 0.44, -0.04), (0.078, 0.082, 0.098)), cap((0, 0.415, -0.10), (0, 0.385, -0.25), 0.040, 0.026), ell((0, 0.385, -0.262), (0.032, 0.034, 0.018)), k=0.03)
    m.add(skull, SKIN_, "head", 0.0080, 620)
    crown = [lock([(x, 0.505, -0.02 + 0.03 * abs(k)), (x * 1.8, 0.565, 0.0 + 0.02 * k), (x * 2.1, 0.605, 0.02)], [0.018, 0.013, 0.004], n=6) for k, x in ((-1, -0.034), (0, 0.0), (1, 0.034))]
    spines = [lock([(0, 0.30 - 0.105 * k, 0.05 + 0.028 * math.sin(k * 1.1)), (0, 0.32 - 0.105 * k, 0.115 + 0.02 * math.sin(k * 1.1))], [0.020, 0.004], n=5) for k in range(5)]
    m.add(U(*crown, *spines), ACC, "head", 0.0070, 420)
    eye(m, (0.066, 0.452, -0.085), 0.027, "head", (0.9, 0.1, -0.5), PALE)
    m.add(plate(lambda x, z: np.hypot((x - 0.0) * 1.0, z) - 0.095, lambda x, z: 0 * x, 0.006).rot((0, 0, 90), (0, 0, 0)).move((0, 0.04, 0.155)), SHELL, "fin", 0.0070, 260, tone=lambda p: 0.80 + 0.3 * (np.sin(np.arctan2(p[:, 1] - 0.04, p[:, 2] - 0.06) * 22) > 0))
    m.bake(reach=0.25).save()


def puffer():
    """The spines are there all the time. It just isn't always this shape about them."""
    J = {"body": (None, (0, 0, 0)), "tail": ("body", (0, 0, 0.32)), "fin_r": ("body", (0.28, 0, -0.04)), "fin_l": ("body", (-0.28, 0, -0.04))}
    m = Model("puffer", J)
    ball = U(ell((0, 0, 0), (0.30, 0.29, 0.34)), ell((0, 0.02, -0.28), (0.14, 0.12, 0.12)), ell((0, 0.0, 0.30), (0.10, 0.10, 0.14)), k=0.10)
    m.add(both(ball, above(-0.055)), SKIN_, "body", 0.0120, 1100, tone=lambda p: 0.82 + 0.28 * (np.sin(p[:, 0] * 26) * np.sin(p[:, 2] * 24 + 0.7) < 0.28))
    m.add(both(ball, below(-0.055)), PALE, "body", 0.0125, 620)
    sp = []
    g = np.random.default_rng(3)
    for i in range(64):
        y = 1 - 2 * (i + 0.5) / 64
        r, a = math.sqrt(1 - y * y), i * 2.39996
        d = np.array((r * math.cos(a), y, r * math.sin(a)))
        if d[2] < -0.72 or d[2] > 0.86:
            continue
        b = d * (0.285, 0.275, 0.325)
        sp.append(lock([tuple(b), tuple(b + d * 0.085)], [0.017, 0.003], n=4))
    m.add(U(*sp), ACC, "body", 0.0085, 1500)
    m.add(tor((0, -0.005, -0.392), 0.036, 0.017, "z", None, (1.25, 0.85)), PALE, "body", 0.0075, 220, tone=flat(0.86))
    eye(m, (0.150, 0.110, -0.275), 0.056, "body", (0.75, 0.25, -0.7), PALE)
    fan = lambda c, r, t: plate(lambda x, z: soft(np.hypot(x - c[0], z - c[1]) - r, np.abs(np.arctan2(x - c[0], z - c[1])) - t, 0.02), lambda x, z: 0 * x, 0.007)
    tailf = plate(lambda x, z: np.maximum(np.hypot(x, z - 0.34) - 0.21, np.abs(x) - 0.10 - 0.42 * np.clip(z - 0.38, 0, 1)), lambda x, z: 0 * x, 0.008).rot((0, 0, 90), (0, 0, 0))
    m.add(both(tailf, F(lambda p: 0.36 - p[:, 2])), SHELL, "tail", 0.0080, 300, tone=lambda p: 0.80 + 0.3 * (np.sin(p[:, 1] * 90) > 0))
    side = plate(lambda x, z: lobe(x, z, 0.38, 0.0, 0.12, 0.085), lambda x, z: 0.0 * x, 0.007)
    m.add(side, SHELL, "fin_r", 0.0075, 220, mirror=True, tone=lambda p: 0.82 + 0.28 * (np.sin(p[:, 2] * 90) > 0))
    top = plate(lambda x, z: lobe(x, z, 0.30, 0.20, 0.10, 0.07), lambda x, z: 0 * x, 0.007).rot((0, 0, 90), (0, 0, 0))
    m.add(top, SHELL, "body", 0.0075, 160)
    m.bake(reach=0.3).save()


ALL = (turtle, ray, octopus, seahorse, puffer)
if __name__ == "__main__":
    bpy.ops.wm.read_factory_settings(use_empty=True)
    if "--only" in sys.argv:
        for name in sys.argv[sys.argv.index("--only") + 1].split(","):
            globals()[name]()
    else:
        for f in ALL:
            f()
    print("REEF DONE")
