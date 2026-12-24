# Lanternmire, the drowned forest (see sdfkit.py).
#   blender -b --python make_mire.py -- --only morel,gulper
# Scenery slots: 0 bark, 1 moss, 2 cap, 3 cap spots, 4 gills (lit), 5 stalk,
# 6 leaf, 7 petal, 8 brass, 9 flame, 10 dark, 11 iron, 12 stone, 15 white.
import os
import sys

sys.path.append(os.path.dirname(os.path.abspath(__file__)))
from make_people import *
from make_townsfolk import scalp
from make_foes import rags
from make_beasts import eyeball, flat, tone, crust, barnacle
from sdfkit import _n

BARK, MOSS, CAP, SPOT, GILL, STALK, LEAF, PETAL, GOLD, FLAME, INK, IRON, STONE = range(13)


def shroom(c, h, r, seed=0, lean=(0, 0), squash=0.55, curl=0.0, stem=0.22):
    """Fields of one toadstool: (stalk, cap, gills, spots). c is the foot."""
    c = np.array(c, float)
    g = np.random.default_rng(seed)
    top = c + (lean[0], h, lean[1])
    st = lock([tuple(c - (0, 0.05, 0)), tuple(c + (lean[0] * 0.25, h * 0.45, lean[1] * 0.25)), tuple(top)], [r * stem * 1.5, r * stem * 0.92, r * stem * 1.05], n=12)
    st = st.plus(lambda p: -0.010 * r * np.cos(np.arctan2(p[:, 0] - c[0], p[:, 2] - c[2]) * 9))
    wob = lambda p: 0.05 * r * np.sin(np.arctan2(p[:, 0] - top[0], p[:, 2] - top[2]) * 5 + seed)
    dome = ell(tuple(top), (r, r * squash, r)).plus(lambda p: -wob(p) * sm(0.5, 1.0, np.hypot(p[:, 0] - top[0], p[:, 2] - top[2]) / r))
    lip = rev(tuple(top), [(r * 0.60, -0.02 * r), (r * 0.99, -0.13 * r - curl * r), (r * 1.03, -0.05 * r - curl * r), (r * 0.94, 0.12 * r), (r * 0.60, 0.20 * r)], 0.012 * r)
    cap_ = U(both(dome, above(top[1] - 0.02 * r), k=0.03 * r), lip.plus(lambda p: -wob(p)), k=0.09 * r)
    gl = rev(tuple(top), [(r * 0.16, -0.12 * r), (r * 0.94, -0.09 * r - curl * r * 0.8), (r * 0.94, 0.03 * r), (r * 0.16, 0.03 * r)], 0.0).plus(lambda p: -0.022 * r * np.cos(np.arctan2(p[:, 0] - top[0], p[:, 2] - top[2]) * 30))
    sp = []
    for k in range(9):
        a, t = k * 2.39996 + seed, 0.16 + 0.72 * ((k * 0.618 + 0.1) % 1)
        d = np.array([math.sin(a) * t, math.sqrt(1 - t * t), math.cos(a) * t])
        q = top + d * np.array([r, r * squash, r])
        s = r * (0.09 + 0.09 * g.random())
        sp.append(ell(tuple(q), (s, s * 0.55, s), (math.degrees(math.asin(d[2])) * 0.7, 0, -math.degrees(math.asin(d[0])) * 0.7)))
    return st, cap_, gl, U(*sp)


def put_shrooms(m, specs, vox, bone=None, tris=(500, 1300, 700, 500)):
    parts = [shroom(**s) for s in specs]
    m.add(U(*[p[0] for p in parts]), STALK, bone, vox, tris[0] * len(parts), tone=tone(0.72, 1.05, 0.0, 1.0))
    m.add(U(*[p[1] for p in parts]), CAP, bone, vox, tris[1] * len(parts), tone=clumps([p[1] for p in parts], 0.08, 2, 1.0))
    m.add(U(*[p[2] for p in parts]), GILL, bone, vox * 0.95, tris[2] * len(parts))
    m.add(U(*[p[3] for p in parts]), SPOT, bone, vox * 0.8, tris[3] * len(parts))


def shroom_tall():
    m = Model("shroom_tall")
    put_shrooms(m, [dict(c=(0, 0, 0), h=1.55, r=0.62, seed=1, lean=(0.10, 0.04), curl=0.06), dict(c=(0.24, 0, 0.16), h=0.72, r=0.30, seed=4, lean=(0.12, 0.06)), dict(c=(-0.20, 0, 0.18), h=0.46, r=0.21, seed=7, lean=(-0.08, 0.06))], 0.018)
    ring_ = tor((0.07, 1.12, 0.03), 0.150, 0.030, "y", (6, 0, -4)).plus(lambda p: -0.012 * np.cos(np.arctan2(p[:, 0] - 0.07, p[:, 2]) * 11))
    m.add(ring_, STALK, None, 0.0140, 320, tone=flat(1.1))
    m.bake(reach=0.5, ground=0.0).save()


def shroom_wide():
    """Flat-topped: you can stand on it."""
    m = Model("shroom_wide")
    put_shrooms(m, [dict(c=(0, 0, 0), h=0.78, r=0.98, seed=2, squash=0.16, curl=-0.03, stem=0.24)], 0.021, tris=(700, 1500, 1200, 700))
    m.bake(reach=0.5, ground=0.0).save()


def shroom_cluster():
    m = Model("shroom_cluster")
    put_shrooms(m, [dict(c=(math.cos(a) * d, 0, math.sin(a) * d), h=h, r=r, seed=k, lean=(math.cos(a) * 0.08, math.sin(a) * 0.08)) for k, (a, d, h, r) in enumerate(((0.2, 0.05, 0.62, 0.24), (1.8, 0.24, 0.40, 0.18), (3.3, 0.26, 0.48, 0.17), (4.8, 0.25, 0.30, 0.15), (5.7, 0.30, 0.22, 0.12)))], 0.0125, tris=(220, 520, 260, 220))
    m.bake(reach=0.35, ground=0.0).save()


def mangrove():
    """A tree on stilts, hung with moss. About three units tall."""
    m = Model("mangrove")
    parts = [lock([(0, 0.85, 0), (0.05, 1.45, 0.02), (-0.04, 1.95, -0.03)], [0.200, 0.150, 0.135], n=14)]
    for k in range(8):
        a = k * math.tau / 8 + 0.25 * math.sin(k * 3)
        r = 0.80 + 0.18 * math.sin(k * 2.1)
        parts.append(lock([(math.cos(a) * 0.06, 0.98, math.sin(a) * 0.06), (math.cos(a) * r * 0.55, 0.86, math.sin(a) * r * 0.55), (math.cos(a + 0.12) * r * 0.92, 0.42, math.sin(a + 0.12) * r * 0.92), (math.cos(a + 0.2) * r, -0.12, math.sin(a + 0.2) * r)], [0.100, 0.080, 0.062, 0.048], n=16))
    tips = []
    for k in range(6):
        a = k * math.tau / 6 + 0.5
        r = 0.95 + 0.12 * math.sin(k * 5)
        e = (math.cos(a) * r, 2.45 + 0.22 * math.sin(k * 2.7), math.sin(a) * r)
        tips.append(e)
        parts.append(lock([(-0.04, 1.86, -0.03), (math.cos(a) * r * 0.40, 2.12, math.sin(a) * r * 0.40), (math.cos(a - 0.15) * r * 0.75, 2.26, math.sin(a - 0.15) * r * 0.75), e], [0.105, 0.078, 0.056, 0.030], n=14))
    body = U(*parts, k=0.07).plus(lambda p: -0.012 * np.sin(p[:, 1] * 24 + 4 * np.sin(np.arctan2(p[:, 0], p[:, 2]) * 3)) * 0.6 - 0.008 * np.cos(np.arctan2(p[:, 0], p[:, 2]) * 13 + p[:, 1] * 5))
    lo, hi = (-1.4, -0.12, -1.4), (1.4, 3.2, 1.4)
    m.add(body, BARK, None, 0.026, 4200, lo=lo, hi=hi, tone=tone(0.68, 1.05, 0.0, 2.2))
    leaf = [ell((e[0] * 0.92, e[1] + 0.10, e[2] * 0.92), (0.52, 0.24, 0.52)) for e in tips] + [ell((0, 2.72, 0), (0.70, 0.30, 0.70))]
    crown = U(*leaf, k=0.10).plus(lambda p: -0.050 * np.abs(np.sin(p[:, 0] * 11 + 1) * np.sin(p[:, 2] * 12) * np.sin(p[:, 1] * 13 + 2)))
    m.add(crown, LEAF, None, 0.032, 2400, lo=(-1.7, 1.8, -1.7), hi=(1.7, 3.3, 1.7), tone=tone(0.74, 1.14, 2.2, 3.0))
    g = np.random.default_rng(6)
    hang = []
    for k in range(26):
        a = g.random() * math.tau
        r = 0.45 + 0.75 * g.random()
        x, z = math.cos(a) * r, math.sin(a) * r
        l = 0.35 + 0.55 * g.random()
        hang.append(lock([(x, 2.36, z), (x + 0.03, 2.36 - l * 0.5, z), (x, 2.36 - l, z + 0.02)], [0.042, 0.050, 0.004], 0.4, (math.cos(a), 0, math.sin(a)), 7))
    m.add(U(*hang), MOSS, None, 0.017, 2200, lo=(-1.5, 1.2, -1.5), hi=(1.5, 2.5, 1.5), tone=clumps(hang, 0.14, 4, 1.0))
    m.bake(reach=0.7).save()


def great_lantern():
    """A lamp twice a sailor's height: stone foot, iron cage, room for one wisp."""
    m = Model("great_lantern")
    m.add(rev((0, 0, 0), [(0, 0), (0.62, 0), (0.60, 0.16), (0.48, 0.20), (0.46, 0.34), (0.30, 0.42), (0, 0.42)], 0.02).plus(lambda p: 0.012 * np.sin(p[:, 0] * 21) * np.sin(p[:, 2] * 19 + p[:, 1] * 24)), STONE, None, 0.020, 900)
    m.add(both(rev((0, 0, 0), [(0, 0.16), (0.65, 0.12), (0.63, 0.22), (0.50, 0.25), (0, 0.25)], 0.02), F(lambda p: 0.18 + 0.05 * np.sin(np.arctan2(p[:, 0], p[:, 2]) * 7) - p[:, 1])), MOSS, None, 0.019, 420)
    pole = lock([(0, 0.38, 0), (0.02, 0.95, 0), (0, 1.55, 0)], [0.105, 0.075, 0.095], n=12)
    vine = lock([(math.cos(t) * 0.105, 0.42 + t * 0.105, math.sin(t) * 0.105) for t in np.linspace(0, 10.2, 22)], [0.026, 0.022, 0.018], n=60)
    m.add(pole, IRON, None, 0.0150, 460)
    m.add(vine, MOSS, None, 0.0130, 900)
    cage = [rev((0, 0, 0), [(0, 1.50), (0.30, 1.52), (0.36, 1.60), (0.34, 1.64), (0, 1.62)], 0.01), rev((0, 0, 0), [(0, 2.50), (0.12, 2.44), (0.38, 2.24), (0.42, 2.18), (0.34, 2.16), (0, 2.20)], 0.01), tor((0, 2.60, 0), 0.075, 0.022, "z")]
    for k in range(6):
        a = k * math.tau / 6
        cage.append(lock([(math.cos(a) * 0.31, 1.60, math.sin(a) * 0.31), (math.cos(a) * 0.385, 1.90, math.sin(a) * 0.385), (math.cos(a) * 0.33, 2.20, math.sin(a) * 0.33)], [0.024, 0.022, 0.024], n=10))
    m.add(U(*cage, k=0.012), IRON, None, 0.0150, 2300)
    m.add(tor((0, 1.62, 0), 0.355, 0.022, "y") | tor((0, 2.19, 0), 0.375, 0.022, "y") | ell((0, 2.50, 0), 0.050), GOLD, None, 0.0140, 900)
    m.bake(reach=0.4).save()


def wisp_flame():
    """The light itself: a teardrop with a face. Origin at its middle."""
    m = Model("wisp_flame")
    f = lock([(0, -0.02, 0), (0, 0.12, 0.005), (0.02, 0.24, 0.02), (-0.015, 0.34, 0.05)], [0.150, 0.125, 0.060, 0.004], n=16)
    m.add(f, FLAME, None, 0.0110, 620, tone=tone(0.95, 1.25, -0.1, 0.3))
    m.add(ell((0.052, 0.020, -0.136), (0.017, 0.030, 0.014)).sym(), INK, None, 0.0055, 160)
    m.save()


def lily():
    m = Model("lily")
    notch = F(lambda p: np.maximum(np.abs(p[:, 0]) - 0.16 * np.maximum(-p[:, 2], 0) - 0.01, p[:, 2]))
    pad = cut(F(lambda p: np.maximum(np.hypot(p[:, 0], p[:, 2]) - 0.96 - 0.02 * np.sin(np.arctan2(p[:, 0], p[:, 2]) * 9), np.abs(p[:, 1] - 0.10 * sm(0.72, 0.98, np.hypot(p[:, 0], p[:, 2])) + 0.008 * np.cos(np.arctan2(p[:, 0], p[:, 2]) * 14)) - 0.030)), notch, 0.02)
    m.add(pad, LEAF, None, 0.0190, 1100, tone=lambda p: 0.86 + 0.22 * sm(0.2, 0.95, np.hypot(p[:, 0], p[:, 2])))
    pet = []
    for r in range(3):
        n = 9 - r * 2
        for k in range(n):
            a = k * math.tau / n + r * 0.35
            o = np.array([math.cos(a), 0, math.sin(a)])
            c = np.array([0.40, 0.05, 0.34])
            u = 0.30 - r * 0.075
            pet.append(lock([tuple(c), tuple(c + o * u * 0.62 + (0, 0.06 + r * 0.05, 0)), tuple(c + o * u + (0, 0.17 + r * 0.07, 0))], [0.040, 0.066 - r * 0.010, 0.005], 0.34, tuple(-o + (0, 0.8, 0)), 8))
    m.add(U(*pet), PETAL, None, 0.0110, 1500, tone=clumps(pet, 0.08, 4, 1.02))
    m.add(ell((0.40, 0.13, 0.34), (0.055, 0.060, 0.055)), GOLD, None, 0.0100, 160)
    m.bake(reach=0.25).save()


# ------------------------------------------------------------------ Morel
def morel():
    """The lamplighter: half his height is hat. Moss for a beard, a lamp on a crook."""
    m = person("morel", body_joints(sh=(0.205, 0.905), elbow=0.755, hand=0.565, wrist_x=0.250, hip=(0.09, 0.32), knee=0.18, neck=0.985, chest=0.66, hips=0.42,
                                   extra={"crook": (None, (0.40, 0.0, -0.26)), "lamp": ("crook", (0.215, 1.505, -0.26)), "tail": ("hips", (0, 0.45, 0.12)), "beard": ("head", (0, 1.13, -0.22))}))
    fold = lambda a, y: 0.018 * sm(0.75, 0.05, y) * np.cos(a * 8 + 0.5)
    rows = [(0.10, 0.335, 0.310, 0.030), (0.28, 0.312, 0.288, 0.024), (0.48, 0.282, 0.258, 0.016), (0.66, 0.256, 0.226, 0.010), (0.82, 0.230, 0.194, 0.004), (0.92, 0.172, 0.146, 0.004), (0.98, 0.096, 0.088, 0.004)]
    coat = loft(rows, 0.02, 2.1, fold)
    sway = lambda p: (lambda t: {"tail": t, "hips": (1 - t) * (1 - sm(0.50, 0.68, p[:, 1])), "chest": (1 - t) * sm(0.50, 0.68, p[:, 1])})(0.5 * sm(0.5, 0.08, p[:, 1]))
    m.add(both(coat, rags(0.105, 0.055, 9)), COAT, sway, 0.0135, 1500, tone=tone(0.78, 1.05, 0.1, 0.8))
    for (x, y, w, h, r, sl) in ((0.13, 0.40, 0.055, 0.050, 8, TRIM), (-0.16, 0.30, 0.048, 0.055, -10, ACCENT), (-0.09, 0.56, 0.042, 0.040, 5, TRIM)):
        q = on(coat, x, y)
        m.add(cut(both(coat.grow(0.010), box((x, y, q[2]), (w, h, 0.08), 0.006, (0, 0, r))), coat.grow(-0.01)), sl, sway, 0.0090, 160, crease=30)
    m.add(cut(both(coat.grow(0.022), band(0.560, 0.612), k=0.005), coat.grow(-0.01)), LEATHER, "hips", 0.0105, 460)
    buckle(m, coat.grow(0.022), 0.586, 0.042, 0.036)
    for (x, y, r, sl) in ((0.235, 0.505, 0.034, EXTRA), (0.175, 0.490, 0.028, ACCENT)):
        z = -0.14 if x > 0.2 else -0.205
        m.add(cap((x, y, z), (x, y - 0.045, z - 0.004), r), sl, "hips", 0.0080, 200)
        m.add(cap((x, y + 0.035, z), (x, y + 0.055, z), r * 0.42), BRASS, "hips", 0.0065, 80)
    m.add(ell((0.095, 0.045, -0.060), (0.070, 0.052, 0.125)), BOOT, "hips", 0.0110, 320, mirror=True)
    ax = 0.250
    arms(m, (0.205, 0.905), (0.236, 0.755), (ax, 0.655), (0.080, 0.072, 0.078), COAT, 460, 0.007)
    m.add(rev((ax, 0, 0), [(0.052, 0.636), (0.090, 0.630), (0.096, 0.676), (0.056, 0.682)], 0.005), TRIM, "fore_r", 0.0085, 280, mirror=True, group="arm")
    hands(m, (ax, 0.565), right="loose", left="open", s=0.90)
    # A round face, a big nose, a beard of hanging moss.
    cy = 1.215
    skull = head_shape(cy, w=1.0, jaw=1.06, cheek=1.22, nose=1.60, nose_w=1.10, nose_up=-0.008, neck=(0.95, 0.074))
    neck = lambda p: {"head": sm(0.98, 1.06, p[:, 1]), "chest": 1 - sm(0.98, 1.06, p[:, 1])}
    m.add(skull, SKIN, neck, 0.0068, 5200, face=skull.face, lo=(-0.42, 0.93, -0.5), hi=(0.42, cy + 0.42, 0.42))
    bw = lambda p: (lambda t: {"beard": t, "head": 1 - t})(0.9 * sm(1.17, 1.00, p[:, 1]))
    bd = []
    for k, x in enumerate(np.linspace(-0.225, 0.225, 11)):
        e = abs(x)
        l = 0.30 - e * 0.55 + 0.035 * (k % 3)
        bd.append(lock([(x, 1.140 + e * 0.30, -0.232 + e * 0.42), (x * 1.12, 1.140 + e * 0.30 - l * 0.5, -0.285 + e * 0.44), (x * 1.04 + 0.012 * (-1) ** k, 1.140 + e * 0.30 - l, -0.270 + e * 0.40)], [0.036, 0.046, 0.004], 0.55, (x * 2.3, 0, -1), 10))
    m.add(U(*bd, k=0.006), HAIR, bw, 0.0098, 1500, tone=clumps(bd, 0.13, 4, 0.98), crease=50)
    m.add(U(*[lock([(s * 0.006, 1.142, -0.315), (s * 0.075, 1.128, -0.318), (s * 0.150, 1.080, -0.275)], [0.018, 0.034, 0.005], 0.8, (0, 0.2, -1), 10) for s in (-1, 1)], k=0.004), HAIR, "head", 0.0085, 460, tone=flat(1.12))
    m.add(U(*[lock([(s * 0.040, cy + 0.085, -0.268), (s * 0.105, cy + 0.112, -0.272), (s * 0.182, cy + 0.082, -0.222)], [0.018, 0.026, 0.006], 0.8, (0, 0, -1), 10) for s in (-1, 1)]), HAIR, "head", 0.0078, 420)
    # The hat.
    y = 1.395
    dome = ell((0.015, y + 0.03, 0.030), (0.565, 0.345, 0.560)).plus(lambda p: -0.018 * np.sin(np.arctan2(p[:, 0], p[:, 2]) * 5 + 1) * sm(0.3, 0.55, np.hypot(p[:, 0], p[:, 2])))
    hat = U(both(dome, above(y + 0.02), k=0.02), rev((0.015, y, 0.030), [(0.34, 0.0), (0.575, -0.085), (0.600, -0.040), (0.545, 0.060), (0.34, 0.11)], 0.010), k=0.05)
    m.add(hat, TOP, "head", 0.0135, 2000, tone=tone(0.84, 1.10, 1.30, 1.74))
    m.add(rev((0.015, y, 0.030), [(0.20, -0.035), (0.545, -0.062), (0.545, 0.03), (0.20, 0.03)], 0.0).plus(lambda p: -0.012 * np.cos(np.arctan2(p[:, 0] - 0.015, p[:, 2] - 0.03) * 34)), SHIRT, "head", 0.0110, 1300)
    g = np.random.default_rng(3)
    sp = []
    for k in range(13):
        a, t = k * 2.39996, 0.12 + 0.78 * ((k * 0.618) % 1)
        d = np.array([math.sin(a) * t, math.sqrt(1 - t * t), math.cos(a) * t])
        q = np.array((0.015, y + 0.03, 0.030)) + d * np.array([0.565, 0.345, 0.560])
        s = 0.045 + 0.040 * g.random()
        sp.append(ell(tuple(q), (s, s * 0.5, s), (math.degrees(math.asin(d[2])) * 0.7, 0, -math.degrees(math.asin(d[0])) * 0.7)))
    m.add(U(*sp), WHITE, "head", 0.0100, 1100)
    # A crook with a lamp swinging from it.
    cx, cz = 0.40, -0.26
    m.add(lock([(cx, 0, cz), (cx + 0.012, 0.45, cz), (cx - 0.008, 0.95, cz), (cx + 0.005, 1.38, cz), (cx + 0.05, 1.60, cz), (cx + 0.150, 1.655, cz), (cx + 0.215, 1.580, cz), (cx + 0.215, 1.510, cz)], [0.022, 0.024, 0.024, 0.025, 0.024, 0.021, 0.017, 0.010], n=34), EXTRA2, "crook", 0.0085, 760, tone=lambda p: 1 + 0.12 * np.sin(p[:, 1] * 50 + p[:, 0] * 90))
    lx, ly = cx + 0.215, 1.330
    cg = [rev((lx, 0, cz), [(0, ly + 0.120), (0.024, ly + 0.118), (0.080, ly + 0.080), (0.084, ly + 0.066), (0, ly + 0.066)], 0.004), rev((lx, 0, cz), [(0, ly - 0.100), (0.078, ly - 0.100), (0.084, ly - 0.074), (0, ly - 0.074)], 0.004), tor((lx, ly + 0.145, cz), 0.026, 0.0065, "z")]
    cg += [cap((lx + dx, ly - 0.08, cz + dz), (lx + dx, ly + 0.07, cz + dz), 0.0068) for dx, dz in ((0.062, 0), (-0.062, 0), (0, 0.062), (0, -0.062))]
    m.add(U(*cg), STEEL, "lamp", 0.0072, 1000, group="lamp")
    m.add(ell((lx, ly - 0.005, cz), (0.044, 0.056, 0.044)), BRASS, "lamp", 0.0085, 200, group="lamp", tone=flat(1.0))
    m.bake().save()


# ------------------------------------------------------------------ sporeling
def sporeling():
    """A walking toadstool with a temper."""
    m = Model("sporeling", {"body": (None, (0, 0.26, 0)), "cap": ("body", (0, 0.46, 0)), "arm_r": ("body", (0.13, 0.36, -0.02)), "arm_l": ("body", (-0.13, 0.36, -0.02)),
                            "leg_r": ("body", (0.075, 0.14, 0)), "leg_l": ("body", (-0.075, 0.14, 0))})
    stalk = U(ell((0, 0.27, 0), (0.165, 0.185, 0.155)), cap((0, 0.36, 0), (0, 0.50, 0), 0.120, 0.110), k=0.08)
    m.add(stalk, STALK, "body", 0.0098, 900, tone=tone(0.80, 1.05, 0.1, 0.5))
    m.add(rev((0, 0.445, 0), [(0.10, -0.020), (0.215, -0.050), (0.225, -0.034), (0.10, 0.020)], 0.004).plus(lambda p: -0.006 * np.cos(np.arctan2(p[:, 0], p[:, 2]) * 12)), STALK, "cap", 0.0080, 460, tone=flat(1.12))
    t = np.array((0, 0.535, 0.0))
    dome = ell(tuple(t), (0.335, 0.265, 0.330)).plus(lambda p: -0.014 * np.sin(np.arctan2(p[:, 0], p[:, 2]) * 5 + 1) * sm(0.15, 0.33, np.hypot(p[:, 0], p[:, 2])))
    m.add(U(both(dome, above(t[1] + 0.005), k=0.015), rev(tuple(t), [(0.20, 0.0), (0.335, -0.055), (0.352, -0.026), (0.315, 0.040), (0.20, 0.07)], 0.006), k=0.03), CAP, "cap", 0.0105, 1500, tone=tone(0.86, 1.10, 0.48, 0.8))
    m.add(rev(tuple(t), [(0.09, -0.030), (0.315, -0.040), (0.315, 0.02), (0.09, 0.02)], 0.0).plus(lambda p: -0.008 * np.cos(np.arctan2(p[:, 0], p[:, 2]) * 26)), GILL, "cap", 0.0088, 760)
    sp = []
    for k in range(9):
        a, q_ = k * 2.39996 + 0.6, 0.14 + 0.74 * ((k * 0.618) % 1)
        d = np.array([math.sin(a) * q_, math.sqrt(1 - q_ * q_), math.cos(a) * q_])
        s = 0.030 + 0.022 * ((k * 0.37) % 1)
        sp.append(ell(tuple(t + d * np.array((0.335, 0.265, 0.330))), (s, s * 0.55, s), (math.degrees(math.asin(d[2])) * 0.7, 0, -math.degrees(math.asin(d[0])) * 0.7)))
    m.add(U(*sp), SPOT, "cap", 0.0080, 760)
    m.add(ell((0.062, 0.335, -0.143), (0.024, 0.036, 0.018)).sym(), INK, "body", 0.0060, 240)
    m.add(ell((0.070, 0.348, -0.160), 0.0085).sym(), 15, "body", 0.0040, 80)
    m.add(lock([(0.026, 0.405, -0.128), (0.066, 0.388, -0.150), (0.106, 0.404, -0.120)], [0.007, 0.012, 0.006], n=8).sym(), INK, "body", 0.0055, 200)
    m.add(lock([(-0.032, 0.268, -0.155), (0, 0.254, -0.160), (0.032, 0.268, -0.155)], [0.005, 0.0075, 0.005], n=8), INK, "body", 0.0048, 90)
    m.add(U(cap((0.13, 0.36, -0.02), (0.215, 0.285, -0.055), 0.034, 0.030), ell((0.225, 0.270, -0.062), 0.040), k=0.015), STALK, "arm_r", 0.0085, 260, mirror=True, tone=flat(0.95))
    m.add(U(cap((0.075, 0.15, 0), (0.080, 0.06, -0.01), 0.045, 0.040), ell((0.082, 0.040, -0.035), (0.054, 0.040, 0.076)), k=0.02), STALK, "leg_r", 0.0088, 260, mirror=True, tone=flat(0.85))
    m.bake(reach=0.25, ground=0.0).save()


# ------------------------------------------------------------------ the Gulper
def gulper():
    """All mouth: a marsh angler on stub legs with a lamp for bait. Drawn at a third of its size."""
    m = Model("gulper", {"body": (None, (0, 0.50, 0.10)), "jaw": ("body", (0, 0.40, 0.02)), "lure": ("body", (0, 0.98, -0.05)), "lure2": ("lure", (0, 1.34, -0.46)), "tail": ("body", (0, 0.48, 0.60)),
                         "fin_r": ("body", (0.52, 0.42, 0.20)), "fin_l": ("body", (-0.52, 0.42, 0.20)), "leg_r": ("body", (0.36, 0.24, 0.16)), "leg_l": ("body", (-0.36, 0.24, 0.16)), "tongue": ("jaw", (0, 0.34, -0.10))})
    trunk = U(ell((0, 0.52, 0.12), (0.62, 0.48, 0.56)), ell((0, 0.56, -0.24), (0.60, 0.40, 0.40)), ell((0, 0.50, 0.56), (0.30, 0.28, 0.30)), k=0.16)
    maw = ell((0, 0.44, -0.50), (0.485, 0.260, 0.480))
    line = F(lambda p: 0.430 + 0.07 * (p[:, 0] / 0.6) ** 2 - p[:, 1])
    split = lambda p: np.where(p[:, 2] < 0.04, line(p), -1.0)
    warts = []
    g = np.random.default_rng(12)
    for k in range(30):
        a, t = k * 2.39996, 0.2 + 0.7 * ((k * 0.618) % 1)
        d = np.array([math.sin(a) * t, math.sqrt(1 - t * t), math.cos(a) * t])
        q = snap(trunk, np.array([(0, 0.52, 0.12) + d * np.array((0.62, 0.48, 0.60))]), 0.3, 8)[0]
        if q[2] > -0.34:
            warts.append(ell(tuple(q), 0.026 + 0.030 * g.random()))
    hide = U(trunk, *warts, k=0.028)
    lipu = lock([(-0.575, 0.505, -0.10), (-0.48, 0.475, -0.40), (-0.25, 0.440, -0.585), (0, 0.432, -0.635), (0.25, 0.440, -0.585), (0.48, 0.475, -0.40), (0.575, 0.505, -0.10)], [0.040, 0.052, 0.056, 0.056, 0.056, 0.052, 0.040], n=34)
    m.add(U(cut(both(hide, F(split), k=0.01), maw, 0.02), both(lipu, F(lambda p: line(p) - 0.02)), k=0.025), 0, "body", 0.0165, 3200, tone=tone(0.74, 1.08, 0.2, 0.95))
    m.add(both(both(maw.grow(0.030) - maw.grow(0.0), F(lambda p: line(p) - 0.03)), trunk.grow(-0.030)), 4, "body", 0.0190, 620, tone=flat(0.62))
    lower = both(U(ell((0, 0.36, -0.14), (0.585, 0.270, 0.500)), ell((0, 0.30, 0.02), (0.50, 0.22, 0.44)), k=0.08), F(lambda p: p[:, 1] - 0.415 - 0.07 * (p[:, 0] / 0.6) ** 2), k=0.02)
    jw = lambda p: (lambda t: {"jaw": t, "body": 1 - t})(sm(0.22, -0.05, p[:, 2]))
    m.add(cut(lower, ell((0, 0.445, -0.30), (0.470, 0.200, 0.420)), 0.02), 1, jw, 0.0165, 2000, tone=tone(0.78, 1.05, 0.1, 0.42))
    m.add(both(cut(ell((0, 0.445, -0.30), (0.490, 0.220, 0.440)), ell((0, 0.455, -0.30), (0.470, 0.200, 0.420))), below(0.385)) & lower.grow(-0.012), 4, "jaw", 0.0180, 560, tone=flat(0.7))
    m.add(lock([(0, 0.330, -0.05), (0, 0.360, -0.30), (0, 0.345, -0.52)], [0.150, 0.165, 0.080], 0.36, (0, 1, 0), 10), 9, "tongue", 0.0150, 320)
    up_, dn_ = [], []
    for k in range(-6, 7):
        a = k * 0.215
        x, z = math.sin(a) * 0.535, -0.03 - math.cos(a) * 0.575
        L = 0.20 if k % 3 == 0 else 0.125
        y = 0.430 + 0.07 * (x / 0.6) ** 2
        up_.append(lock([(x, y + 0.02, z), (x * 0.99, y - L * 0.55, z - 0.012), (x * 0.95, y - L, z + 0.018)], [0.034, 0.025, 0.003], n=6))
        a2 = a + 0.107
        x, z = math.sin(a2) * 0.500, -0.10 - math.cos(a2) * 0.500
        y = 0.400 + 0.07 * (x / 0.6) ** 2
        dn_.append(lock([(x, y - 0.03, z), (x, y + L * 0.45, z - 0.010), (x * 0.96, y + L * 0.85, z + 0.014)], [0.030, 0.022, 0.003], n=6))
    m.add(U(*up_), 15, "body", 0.0100, 1100, tone=flat(0.95))
    m.add(U(*dn_), 15, "jaw", 0.0100, 1100, tone=flat(0.95))
    eyeball(m, (0.315, 0.870, -0.300), 0.105, "body", (0.45, 0.05, -1), "v", 0.20, 0, -18)
    # Lure: a bent rod and a glowing bulb.
    rod = lock([(0, 0.96, -0.04), (0, 1.22, -0.10), (0, 1.40, -0.34), (0, 1.34, -0.56)], [0.050, 0.034, 0.026, 0.020], n=18)
    m.add(rod, 2, lambda p: (lambda t: {"lure2": t, "lure": 1 - t})(sm(-0.30, -0.48, p[:, 2])), 0.0120, 420)
    m.add(U(ell((0, 1.215, -0.585), (0.095, 0.110, 0.095)), cap((0, 1.31, -0.575), (0, 1.35, -0.560), 0.038, 0.026), k=0.03), 5, "lure2", 0.0110, 420)
    m.add(U(*[lock([(math.sin(a) * 0.06, 1.300, -0.578 + math.cos(a) * 0.06), (math.sin(a) * 0.115, 1.255, -0.582 + math.cos(a) * 0.115), (math.sin(a) * 0.105, 1.165, -0.584 + math.cos(a) * 0.105)], [0.014, 0.016, 0.003], n=7) for a in np.linspace(0, math.tau, 7)[:-1]]), 2, "lure2", 0.0085, 460)
    # Sail of spines, side fins, tail.
    for k in range(6):
        z = 0.06 + 0.125 * k
        q = snap(trunk, np.array([[0, 1.1, z]]), 0.4, 12)[0]
        m.add(lock([tuple(q - (0, 0.04, 0)), tuple(q + (0, 0.13, 0.03)), tuple(q + (0, 0.25 - 0.02 * k, 0.10))], [0.034, 0.024, 0.004], n=7), 15, "body", 0.0105, 110, tone=flat(0.85))
    web = F(lambda p: np.maximum(np.maximum(np.abs(p[:, 0]) - 0.012, trunk(p) - 0.175 + 0.06 * np.abs(np.sin((p[:, 2] - 0.06) * math.pi / 0.125))), np.maximum(-p[:, 2] + 0.05, p[:, 2] - 0.72)))
    m.add(both(web, above(0.70, (0, -0.40))), 4, "body", 0.0125, 620, tone=flat(1.05))
    fan = lambda s: U(*[lock([(0.50, 0.42, 0.18), (0.50 + 0.17 * math.cos(a), 0.42 + 0.20 * math.sin(a), 0.30), (0.50 + 0.36 * math.cos(a), 0.42 + 0.40 * math.sin(a), 0.40)], [0.040, 0.070, 0.008], 0.24, (-math.sin(a) * 0.4, math.cos(a) * 0.4, -1), 9) for a in (-0.5, -0.1, 0.3, 0.7)], k=0.02)
    m.add(fan(1), 4, "fin_r", 0.0130, 620, mirror=True)
    m.add(U(*[lock([(0, 0.50, 0.66), (0, 0.50 + 0.24 * math.sin(a), 0.66 + 0.26 * math.cos(a)), (0, 0.50 + 0.46 * math.sin(a), 0.66 + 0.50 * math.cos(a))], [0.075, 0.090, 0.010], 0.26, (1, 0, 0), 9) for a in (-0.7, -0.2, 0.3, 0.8)], k=0.02), 4, "tail", 0.0140, 620)
    leg = U(ell((0.38, 0.220, 0.160), (0.130, 0.150, 0.170)), cap((0.40, 0.16, 0.12), (0.42, 0.055, 0.06), 0.085, 0.070), *[cap((0.42, 0.045, 0.05), (0.42 + 0.11 * dx, 0.036, -0.10 + 0.03 * abs(dx)), 0.042, 0.032) for dx in (-1, 0, 1)], k=0.03)
    m.add(both(leg, above(0.0)), 2, "leg_r", 0.0135, 620, mirror=True)
    m.add(crust(hide, [(0.40, 0.9, 0.20, 1.2), (0.48, 0.8, 0.10, 0.8), (-0.42, 0.9, 0.16, 1.0), (-0.34, 0.95, 0.30, 1.3), (0.20, 0.95, 0.42, 0.9), (-0.5, 0.75, 0.30, 0.8)], 0.050), 3, "body", 0.0105, 900)
    m.bake(reach=0.4).save()


CAST = (morel, sporeling, gulper, shroom_tall, shroom_wide, shroom_cluster, mangrove, great_lantern, wisp_flame, lily)

if __name__ == "__main__":
    bpy.ops.wm.read_factory_settings(use_empty=True)
    if "--only" in sys.argv:
        for name in sys.argv[sys.argv.index("--only") + 1].split(","):
            globals()[name]()
    else:
        for f in CAST:
            f()
    print("MIRE DONE")
