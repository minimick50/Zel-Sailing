# Raiders and crews (see sdfkit.py and make_people.py).
#   blender -b --python make_foes.py -- --only redsail,wrecker
import os
import sys

sys.path.append(os.path.dirname(os.path.abspath(__file__)))
from make_people import *
from make_townsfolk import scalp, stripes
from sdfkit import _n


def rags(y0, depth=0.05, n=9.0, seed=0.0):
    """Everything above a torn, zig-zag hem."""
    def fn(p):
        a = np.arctan2(p[:, 0], -p[:, 2])
        t = np.abs(((a + seed) * n / math.pi) % 2 - 1) * 0.6 + np.abs(((a * 1.7 + seed) * n / math.pi) % 2 - 1) * 0.4
        return (y0 + depth * t - p[:, 1]) * 0.75
    return F(fn)


# ------------------------------------------------------------------ Redsail raider
def redsail():
    """A scruffy raider. Slots 12 (bandana), 13 (eye patch) and 14 (beard) can be hidden to vary the crew."""
    m = person("redsail", body_joints(sh=(0.268, 1.215), elbow=1.018, hand=0.765, wrist_x=0.302, neck=1.385,
                                     extra={"tail": ("hips", (0, 0.86, 0.12)), "knot": ("head", (0.14, 1.78, 0.26))}))
    rows = [(0.74, 0.252, 0.210, 0.0), (0.86, 0.246, 0.200, -0.006), (0.98, 0.246, 0.194, -0.006), (1.10, 0.256, 0.188), (1.205, 0.256, 0.170, 0.004), (1.280, 0.196, 0.138, 0.010), (1.335, 0.112, 0.098, 0.012)]
    body = loft(rows, 0.02, 2.2)
    m.add(body, SHIRT, "chest", 0.0130, 700)
    m.add(both(both(body.grow(0.0035), stripes(0.82, 0.092, 0.46)), band(0.83, 1.28)), ACCENT, "chest", 0.0088, 1100)
    m.add(cut(both(loft([(1.27, 0.205, 0.146, 0.010), (1.345, 0.124, 0.112, 0.014)], 0.012, 2.0).grow(0.008), band(1.27, 1.342)), cap((0, 1.2, 0.0), (0, 1.5, 0.0), 0.098)), ACCENT, "chest", 0.0095, 320)
    # Torn waistcoat.
    skirt = coat_skin(leg=0.35, tail=0.45, top=0.84, low=0.62, up=(0.82, 0.95))
    ve = loft([(0.62, 0.300, 0.262, 0.012), (0.76, 0.278, 0.236, 0.006), (0.90, 0.268, 0.222, 0.0), (1.05, 0.274, 0.212), (1.17, 0.274, 0.194, 0.002), (1.255, 0.225, 0.158, 0.010), (1.31, 0.160, 0.130, 0.016)], 0.014, 2.2)
    gap = lambda y: 0.085 + 0.045 * sm(0.95, 0.65, y) - 0.012 * sm(1.0, 1.2, y)
    opening = F(lambda p: np.maximum(np.abs(p[:, 0]) - gap(p[:, 1]), p[:, 2]))
    holes = cap((0.262, 1.170, 0.0), (0.40, 1.150, 0.0), 0.100).sym()
    m.add(cut(cut(both(ve.shell(0.026), rags(0.645, 0.075, 7)), opening, 0.010), holes, 0.010), COAT, skirt, 0.0112, 1900, tone=lambda p: 0.86 + 0.16 * sm(0.65, 1.2, p[:, 1]))
    buttons(m, ve.grow(0.002), [(-0.112, 1.10), (-0.118, 1.02), (-0.122, 0.94)], 0.0160)
    patch = both(both(ve.grow(0.007), box((0.185, 0.80, -0.2), (0.040, 0.042, 0.2), 0.004, (0, 0, 12))), front(0.0))
    m.add(cut(patch, ve.grow(-0.012)), PANTS, skirt, 0.0085, 180, tone=lambda p: 1.35 + 0 * p[:, 0])
    # Sash, belt, a stolen buckle.
    m.add(both(body.grow(0.020), band(0.760, 0.858), k=0.008).plus(lambda p: -0.006 * np.sin(p[:, 1] * 120 + p[:, 0] * 10)), ACCENT, "hips", 0.0110, 620, tone=lambda p: 0.85 + 0 * p[:, 0])
    belt = both(body.grow(0.032), band(0.790, 0.838, (0.05, 0)), k=0.005)
    m.add(cut(belt, body), LEATHER, "hips", 0.0105, 460)
    buckle(m, belt, 0.814, 0.052, 0.044)
    m.ribbon([(-0.225, 0.800, 0.110), (-0.275, 0.700, 0.140), (-0.280, 0.600, 0.150), (-0.300, 0.510, 0.165)], [0.018, 0.044, 0.050, 0.040], (-0.8, 0.1, 0.6), ACCENT, "tail", 0.013, 12)
    # Baggy trousers cut off below the knee, then boots.
    m.add(ell((0, 0.78, 0.0), (0.238, 0.130, 0.194)), PANTS, "hips", 0.016, 260)
    lg = U(cap((0.120, 0.74, 0.005), (0.142, 0.46, -0.004), 0.142, 0.132), cap((0.142, 0.46, -0.004), (0.142, 0.300, 0.0), 0.132, 0.122), k=0.03).plus(lambda p: -0.009 * np.sin(p[:, 1] * 58 + p[:, 2] * 12))
    cone = F(lambda p: (0.285 + 0.045 * np.abs(((np.arctan2(p[:, 0] - 0.142, p[:, 2]) * 7 / math.pi) % 2) - 1) - p[:, 1]) * 0.75)
    m.add(both(lg, cone), PANTS, bend("leg_r", "shin_r", 0.41, 0.06), 0.0125, 760, mirror=True)
    boots(m, 0.138, s=1.0, top=0.31, cuff=False, strap=True)
    # Striped sleeves pushed up, hairy forearms, a leather bracer.
    ax = 0.302
    f = arms(m, (0.268, 1.215), (0.290, 1.018), (ax, 0.955), (0.094, 0.084, 0.080), SHIRT, 460)
    m.add(both(f.grow(0.0035), stripes(0.955, 0.092, 0.46)), ACCENT, bend("arm_r", "fore_r", 1.018, 0.05), 0.0088, 900, mirror=True, group="arm")
    arms(m, (0.292, 1.00), (0.296, 0.970), (ax, 0.858), (0.060, 0.060, 0.046), SKIN, 300, 0.0, 0.0105)
    m.add(rev((ax, 0, 0), [(0.040, 0.850), (0.060, 0.848), (0.068, 0.922), (0.042, 0.926)], 0.005), LEATHER, "fore_r", 0.0085, 280, mirror=True, group="arm")
    hands(m, (ax, 0.770), right="fist", left="loose", s=1.02)
    # Head: a hooked nose, one eye if the patch is on.
    cy = 1.665
    add_head(m, head_shape(cy, w=0.99, jaw=1.06, chin=1.12, cheek=1.0, nose=1.45, nose_w=0.92, nose_up=-0.010, neck=(1.32, 0.086)), cy)
    C, R = scalp(cy, 0.99)
    dome = ell(C, R)
    S = lambda *rows_, r, flat=0.55: strand(C, R, rows_, r, flat)
    m.add(both(dome.grow(0.012), above(1.665, (0, -0.95)), k=0.02), HAIR, "head", 0.0130, 460, tone=lambda p: 0.76 + 0 * p[:, 0])
    # Bandana with crossed bones, tied at the side.
    cloth = both(dome.grow(0.040), above(1.775, (0, -0.24)), k=0.010).plus(lambda p: -0.006 * np.sin(p[:, 0] * 44 - p[:, 1] * 40 + p[:, 2] * 34) * sm(1.80, 1.86, p[:, 1]))
    m.add(cut(cloth, dome.grow(0.004)), TOP, "head", 0.0112, 1100, tone=lambda p: 0.88 + 0.16 * sm(1.76, 1.98, p[:, 1]))
    m.add(cut(both(dome.grow(0.047), band(1.772, 1.806, (0, -0.24)), k=0.005), dome.grow(0.01)), TOP, "head", 0.0100, 420, tone=lambda p: 0.72 + 0 * p[:, 0])
    bone = lambda s_: U(cap((-0.040, -0.028 * s_, -0.9), (0.040, 0.028 * s_, -0.9), 0.0085), *[ell((sx * 0.044 + dx, sx * 0.031 * s_ + dy, -0.9), 0.0125) for sx in (-1, 1) for dx, dy in ((0.007, -0.007 * s_), (-0.007, 0.007 * s_))], k=0.003)
    bones = bone(1) | bone(-1)
    m.add(both(both(dome.grow(0.045), F(lambda p: bones(np.stack((p[:, 0], p[:, 1] - 1.885, np.full(len(p), -0.9)), 1)))), front(-0.05)), WHITE, "head", 0.0055, 620)
    m.add(ell((0.155, 1.768, 0.272), (0.044, 0.036, 0.034)), TOP, "head", 0.0092, 160)
    m.ribbon([(0.160, 1.765, 0.285), (0.215, 1.690, 0.335), (0.235, 1.590, 0.345), (0.275, 1.510, 0.365)], [0.012, 0.040, 0.046, 0.022], (0.6, 0.3, 1), TOP, "knot", 0.012, 11)
    m.ribbon([(0.150, 1.765, 0.290), (0.135, 1.700, 0.345), (0.115, 1.620, 0.355), (0.120, 1.550, 0.370)], [0.012, 0.038, 0.042, 0.020], (0.1, 0.3, 1), TOP, "knot", 0.012, 11)
    under = [S((a, 6, 0.98), (a, -14, 1.10), (a + 3, -36, 1.15), (a - 4, -54 + 8 * (k % 2), 1.30), r=[0.038, 0.066, 0.048, 0.004]) for k, a in enumerate((86, 110, 134, 158, 182, 206, 230, 254, 274))]
    m.add(U(*under, k=0.006), HAIR, "head", 0.0112, 1000, tone=clumps(under, 0.10, 5, 0.94), crease=50)
    # Eye patch.
    e = hit(head_shape(cy, w=0.99, jaw=1.06, chin=1.12, nose=1.45, neck=None), (-0.106, cy - 0.002, -0.8), (0, 0, 1))
    m.add(ell((-0.107, cy - 0.004, e[2] + 0.012), (0.066, 0.064, 0.034), (0, 20, 0)), EXTRA, "head", 0.0085, 240)
    st_ = both(dome.grow(0.012), strip((0.40, 1.0, 0.0), float(np.dot(_n((0.40, 1.0, 0)), (-0.107, cy + 0.010, 0))), 0.0085), k=0.003)
    m.add(both(cut(st_, dome.grow(-0.008)), below(1.80)), EXTRA, "head", 0.0070, 420)
    # Scruffy beard.
    bd = [lock([(x, 1.545 + abs(x) * 0.35, -0.240 + abs(x) * 0.42), (x * 1.12, 1.490 + abs(x) * 0.30, -0.272 + abs(x) * 0.42), (x * 0.95 + 0.010 * (-1) ** k, 1.405 + abs(x) * 0.55, -0.262 + abs(x) * 0.36)], [0.030, 0.042, 0.004], 0.6, (x * 2.4, 0, -1), 10) for k, x in enumerate((-0.190, -0.130, -0.070, -0.018, 0.040, 0.096, 0.155, 0.205))]
    m.add(U(*bd, k=0.006), EXTRA2, "head", 0.0090, 900, tone=clumps(bd, 0.10, 4, 0.98), crease=50)
    m.add(tor((0.296, 1.592, 0.012), 0.027, 0.0068, "x"), BRASS, "head", 0.0060, 200)
    m.bake().save()


def raider_b():
    """Quicker than the others, and does their sums. Same slots as redsail; 14 is the plait."""
    m = person("raider_b", body_joints(sh=(0.250, 1.215), elbow=1.018, hand=0.765, wrist_x=0.290, neck=1.385,
                                      extra={"tail": ("hips", (0, 0.86, 0.12)), "knot": ("head", (-0.12, 1.76, 0.27))}))
    rows = [(0.74, 0.250, 0.196, 0.0), (0.86, 0.212, 0.166, -0.004), (0.96, 0.206, 0.162, -0.006), (1.09, 0.240, 0.186, -0.010), (1.205, 0.240, 0.164, 0.002), (1.280, 0.186, 0.134, 0.010), (1.335, 0.110, 0.098, 0.012)]
    body = loft(rows, 0.02, 2.2)
    m.add(both(body, band(0.70, 1.32)), SHIRT, "chest", 0.0125, 800)
    m.add(both(both(body.grow(0.0035), stripes(0.82, 0.080, 0.46)), band(0.90, 1.27)), ACCENT, "chest", 0.0088, 1200)
    # A leather jerkin, laced, and cut off where it stops being useful.
    skirt = coat_skin(leg=0.35, tail=0.45, top=0.84, low=0.62, up=(0.82, 0.95))
    je = loft([(0.800, 0.232, 0.186, 0.0), (0.90, 0.226, 0.180, -0.004), (1.04, 0.246, 0.194, -0.006), (1.13, 0.258, 0.196, -0.006), (1.20, 0.244, 0.172, 0.0)], 0.014, 2.2)
    gap = lambda y: 0.018 + 0.095 * sm(0.98, 1.20, y)
    m.add(cut(cut(both(je.shell(0.024), above(0.815)), F(lambda p: np.maximum(np.abs(p[:, 0]) - gap(p[:, 1]), p[:, 2])), 0.008), cap((0.250, 1.215, 0.0), (0.42, 1.215, 0.0), 0.105).sym(), 0.010), COAT, "chest", 0.0105, 1700, tone=lambda p: 0.86 + 0.16 * sm(0.80, 1.2, p[:, 1]))
    m.add(U(*[cap((-0.030, y, -0.215), (0.030, y + 0.022, -0.215), 0.0052) for y in np.arange(0.84, 1.02, 0.036)]), SHIRT, "chest", 0.0060, 260)
    pad = both(ell((0.262, 1.222, 0.0), (0.122, 0.082, 0.116)).shell(0.020), above(1.195, (-0.5, 0)))
    m.add(pad | both(ell((0.272, 1.190, 0.0), (0.122, 0.078, 0.114)).shell(0.018), above(1.160, (-0.5, 0))), LEATHER, "arm_r", 0.0095, 620, group="arm")
    m.add(ell((0.330, 1.262, -0.055), 0.012) | ell((0.330, 1.262, 0.055), 0.012) | ell((0.362, 1.212, 0.0), 0.012), BRASS, "arm_r", 0.0065, 160, group="arm")
    m.add(both(body.grow(0.022), band(0.775, 0.862), k=0.008).plus(lambda p: -0.006 * np.sin(p[:, 1] * 120 + p[:, 0] * 10)), ACCENT, "hips", 0.0110, 620, tone=lambda p: 0.85 + 0 * p[:, 0])
    belt = both(body.grow(0.034), band(0.785, 0.828, (-0.10, 0)), k=0.005)
    m.add(cut(belt, body), LEATHER, "hips", 0.0105, 460)
    buckle(m, belt, 0.806, 0.046, 0.040)
    m.ribbon([(0.215, 0.800, 0.100), (0.262, 0.700, 0.130), (0.268, 0.610, 0.140), (0.285, 0.540, 0.150)], [0.018, 0.040, 0.044, 0.034], (0.8, 0.1, 0.6), ACCENT, "tail", 0.013, 12)
    pouch = box((-0.232, 0.752, -0.060), (0.040, 0.052, 0.050), 0.018, (0, 0, -7))
    m.add(pouch, LEATHER, "hips", 0.0090, 240, tone=lambda p: 1.2 + 0 * p[:, 0])
    m.add(ell((0, 0.78, 0.0), (0.226, 0.128, 0.184)), PANTS, "hips", 0.016, 260)
    legs(m, 0.130, r0=0.124, r1=0.098)
    boots(m, 0.130, s=0.96, top=0.47)
    ax = 0.290
    f = arms(m, (0.250, 1.215), (0.276, 1.018), (ax, 1.000), (0.082, 0.070, 0.066), SHIRT, 700)
    m.add(both(f.grow(0.0035), stripes(0.955, 0.080, 0.46)), ACCENT, bend("arm_r", "fore_r", 1.018, 0.05), 0.0088, 900, mirror=True, group="arm")
    arms(m, (0.274, 1.02), (0.280, 0.985), (ax, 0.858), (0.058, 0.058, 0.044), SKIN, 420, 0.0, 0.0100)
    m.add(rev((ax, 0, 0), [(0.036, 0.838), (0.052, 0.836), (0.062, 0.955), (0.040, 0.960)], 0.005).plus(lambda p: -0.0025 * np.sin(p[:, 1] * 190)), LEATHER, "fore_r", 0.0082, 460, mirror=True, group="arm")
    hands(m, (ax, 0.770), right="fist", left="loose", s=0.98, glove=LEATHER)
    cy = 1.665
    add_head(m, head_shape(cy, w=0.95, nose=1.10, nose_w=0.84, neck=(1.32, 0.072)), cy)
    C, R = scalp(cy, 0.95)
    dome = ell(C, R)
    S = lambda *rows_, r, flat=0.55: strand(C, R, rows_, r, flat)
    m.add(both(dome.grow(0.014), above(1.690, (0, -0.95)), k=0.02), HAIR, "head", 0.0120, 560, tone=lambda p: 0.76 + 0 * p[:, 0])
    # A headscarf tied low at the back, a fringe that's escaped, and a plait over the shoulder.
    cloth = both(dome.grow(0.036), above(1.800, (0, -0.42)), k=0.010).plus(lambda p: -0.005 * np.sin(p[:, 0] * 44 - p[:, 1] * 40 + p[:, 2] * 34) * sm(1.82, 1.88, p[:, 1]))
    m.add(cut(cloth, dome.grow(0.004)), TOP, "head", 0.0105, 1200, tone=lambda p: 0.88 + 0.16 * sm(1.76, 1.98, p[:, 1]))
    m.add(cut(both(dome.grow(0.043), band(1.796, 1.826, (0, -0.42)), k=0.005), dome.grow(0.01)), TOP, "head", 0.0095, 460, tone=lambda p: 0.70 + 0 * p[:, 0])
    m.add(ell((-0.105, 1.700, 0.285), (0.044, 0.036, 0.034)), TOP, "head", 0.0092, 160)
    m.ribbon([(-0.110, 1.697, 0.30), (-0.165, 1.62, 0.345), (-0.185, 1.52, 0.350), (-0.225, 1.44, 0.365)], [0.012, 0.038, 0.044, 0.020], (-0.6, 0.3, 1), TOP, "knot", 0.012, 11)
    fr = [S((-6 - 11 * k, 50, 1.00), (-14 - 12 * k, 34, 1.17), (-22 - 13 * k, 14 - 4 * k, 1.17), (-24 - 13 * k, -4 - 9 * k, 1.10), r=[0.026, 0.044, 0.034, 0.004]) for k in range(4)] + [S((10 + 12 * k, 50, 1.00), (18 + 13 * k, 34, 1.16), (28 + 13 * k, 14 - 4 * k, 1.16), (34 + 12 * k, -2 - 9 * k, 1.10), r=[0.026, 0.042, 0.032, 0.004]) for k in range(4)]
    m.add(U(*fr, k=0.006), HAIR, "head", 0.0095, 1300, tone=clumps(fr, 0.12, 3, 0.96), crease=50)
    under = [S((a, 6, 0.98), (a, -14, 1.09), (a + 3, -34, 1.12), (a - 4, -50, 1.18), r=[0.038, 0.062, 0.046, 0.006]) for a in (86, 110, 134, 158, 182, 206, 230, 254, 274)]
    m.add(U(*under, k=0.006), HAIR, "head", 0.0105, 1100, tone=clumps(under, 0.10, 5, 0.94), crease=50)
    pl = braid([(0.170, 1.530, 0.170), (0.215, 1.440, 0.080), (0.170, 1.330, -0.130), (0.150, 1.180, -0.215), (0.150, 1.060, -0.228)], 0.050, 12)
    m.add(U(*pl, k=0.006), EXTRA2, "chest", 0.0095, 1300, tone=clumps(pl, 0.10, 4, 1.0), crease=50)
    m.add(cyl((0.150, 1.030, -0.228), 0.026, 0.016, 0.006) | ell((0.150, 0.990, -0.226), (0.024, 0.040, 0.022)), ACCENT, "chest", 0.0080, 200)
    e = hit(head_shape(cy, w=0.95, nose=1.10, neck=None), (-0.106, cy - 0.002, -0.8), (0, 0, 1))
    m.add(ell((-0.104, cy - 0.004, e[2] + 0.012), (0.062, 0.058, 0.034), (0, 20, 0)), EXTRA, "head", 0.0085, 240)
    st_ = both(dome.grow(0.018), strip((0.40, 1.0, 0.0), float(np.dot(_n((0.40, 1.0, 0)), (-0.107, cy + 0.010, 0))), 0.0085), k=0.003)
    m.add(both(cut(st_, dome.grow(-0.008)), below(1.82)), EXTRA, "head", 0.0070, 420)
    m.add(tor((0.276, 1.592, 0.012), 0.027, 0.0068, "x").sym(), BRASS, "head", 0.0060, 260)
    m.bake().save()


def raider_c():
    """The one they send in first. Same slots as redsail; 14 is the moustache."""
    m = person("raider_c", body_joints(sh=(0.350, 1.240), elbow=1.010, hand=0.750, wrist_x=0.420, hip=(0.150, 0.72), knee=0.40, neck=1.400, chest=0.95, hips=0.78,
                                      extra={"tail": ("hips", (0, 0.82, 0.22)), "knot": ("head", (0.10, 1.80, 0.27))}))
    rows = [(0.68, 0.330, 0.300, -0.010), (0.80, 0.362, 0.344, -0.034), (0.93, 0.368, 0.350, -0.044), (1.06, 0.352, 0.306, -0.026), (1.18, 0.336, 0.244, 0.0), (1.28, 0.262, 0.182, 0.010), (1.350, 0.150, 0.128, 0.014)]
    body = loft(rows, 0.02, 2.2)
    strain = lambda p: -0.0045 * np.sin(p[:, 1] * 80 + np.abs(p[:, 0]) * 24) * np.exp(-((p[:, 1] - 0.90) / 0.12) ** 2)
    m.add(body.plus(strain), SHIRT, "chest", 0.0140, 1200)
    m.add(both(both(body.grow(0.0035), stripes(0.80, 0.104, 0.46)), band(0.80, 1.30)), ACCENT, "chest", 0.0095, 1500)
    # Braces, doing a lot of work.
    for s in (-1, 1):
        q = both(both(body.grow(0.014), F(lambda p, s=s: np.abs(p[:, 0] - s * (0.150 + 0.05 * (p[:, 1] - 1.0))) - 0.030), k=0.004), band(0.80, 1.36))
        m.add(cut(q, body.grow(-0.01)), LEATHER, "chest", 0.0105, 560)
    m.add(U(*[ell(tuple(hit(body, (s * 0.142, 0.845, -0.9), (0, 0, 1)) + np.array([0, 0, -0.018])), 0.020) for s in (-1, 1)]), BRASS, "chest", 0.0080, 120)
    belt = both(body.grow(0.018), band(0.735, 0.822), k=0.006)
    m.add(cut(belt, body.grow(-0.01)), LEATHER, "hips", 0.0110, 620)
    buckle(m, belt, 0.778, 0.078, 0.062)
    m.ribbon([(-0.300, 0.780, 0.150), (-0.345, 0.680, 0.180), (-0.350, 0.580, 0.190), (-0.370, 0.500, 0.200)], [0.018, 0.048, 0.054, 0.042], (-0.8, 0.1, 0.6), ACCENT, "tail", 0.013, 12)
    m.add(ell((0, 0.74, -0.005), (0.318, 0.140, 0.290)), PANTS, "hips", 0.018, 320)
    lg = U(cap((0.150, 0.72, 0.0), (0.164, 0.44, -0.004), 0.176, 0.146), cap((0.164, 0.44, -0.004), (0.164, 0.300, 0.0), 0.146, 0.130), k=0.03).plus(creases((0.160, 0.46, 0), 0.012, 0.09))
    cone = F(lambda p: (0.285 + 0.045 * np.abs(((np.arctan2(p[:, 0] - 0.164, p[:, 2]) * 7 / math.pi) % 2) - 1) - p[:, 1]) * 0.75)
    m.add(both(lg, cone), PANTS, bend("leg_r", "shin_r", 0.41, 0.06), 0.0130, 900, mirror=True)
    m.add(box((0.250, 0.545, -0.155), (0.052, 0.050, 0.030), 0.006, (0, -32, 8)), COAT, "leg_r", 0.0090, 160)
    boots(m, 0.160, s=1.12, top=0.33, cuff=True, strap=True)
    # Sleeves torn off at the shoulder. He says it was a shark.
    ax = 0.420
    arms(m, (0.350, 1.240), (0.392, 1.010), (ax, 0.830), (0.130, 0.106, 0.092), SKIN, 1200, 0.0, 0.0115)
    ragged = F(lambda p: (1.135 + 0.022 * np.abs(((np.arctan2(p[:, 0] - 0.355, p[:, 2]) * 8 / math.pi) % 2) - 1) - p[:, 1]) * 0.8)
    m.add(both(U(ell((0.316, 1.206, 0), (0.138, 0.118, 0.140), (0, 0, -24)), cap((0.342, 1.18, 0), (0.362, 1.09, 0), 0.128, 0.122), k=0.03), ragged), SHIRT, "arm_r", 0.0110, 620, mirror=True, group="arm")
    m.add(rev((ax, 0, 0), [(0.056, 0.822), (0.078, 0.820), (0.090, 0.915), (0.062, 0.920)], 0.006), LEATHER, "fore_r", 0.0095, 320, mirror=True, group="arm")
    m.add(U(*[ell((ax + math.sin(a) * 0.088, 0.868, math.cos(a) * 0.088), 0.013) for a in np.linspace(0, math.tau, 9)[:-1]]), BRASS, "fore_r", 0.0070, 420, mirror=True, group="arm")
    hands(m, (ax, 0.750), right="fist", left="loose", s=1.12)
    cy = 1.680
    add_head(m, head_shape(cy, w=1.08, jaw=1.22, chin=1.30, nose=1.22, nose_w=1.35, neck=(1.33, 0.124)), cy, lo=1.32)
    C, R = scalp(cy, 1.08)
    dome = ell(C, R)
    cloth = both(dome.grow(0.024), above(1.790, (0, -0.24)), k=0.010).plus(lambda p: -0.006 * np.sin(p[:, 0] * 44 - p[:, 1] * 40 + p[:, 2] * 34) * sm(1.81, 1.87, p[:, 1]))
    m.add(cut(cloth, dome.grow(0.002)), TOP, "head", 0.0112, 1100, tone=lambda p: 0.88 + 0.16 * sm(1.76, 1.98, p[:, 1]))
    m.add(cut(both(dome.grow(0.032), band(1.784, 1.820, (0, -0.24)), k=0.005), dome.grow(0.004)), TOP, "head", 0.0100, 460, tone=lambda p: 0.72 + 0 * p[:, 0])
    m.add(ell((0.110, 1.776, 0.285), (0.046, 0.038, 0.036)), TOP, "head", 0.0092, 160)
    m.ribbon([(0.115, 1.773, 0.30), (0.165, 1.695, 0.35), (0.180, 1.600, 0.36), (0.215, 1.520, 0.38)], [0.012, 0.040, 0.046, 0.022], (0.6, 0.3, 1), TOP, "knot", 0.012, 11)
    e = hit(head_shape(cy, w=1.08, jaw=1.22, chin=1.30, nose=1.22, neck=None), (-0.112, cy - 0.002, -0.8), (0, 0, 1))
    m.add(ell((-0.115, cy - 0.004, e[2] + 0.012), (0.068, 0.064, 0.034), (0, 20, 0)), EXTRA, "head", 0.0085, 240)
    st_ = both(dome.grow(0.008), strip((0.40, 1.0, 0.0), float(np.dot(_n((0.40, 1.0, 0)), (-0.112, cy + 0.010, 0))), 0.0085), k=0.003)
    m.add(both(cut(st_, dome.grow(-0.010)), below(1.81)), EXTRA, "head", 0.0070, 420)
    ta = U(*[lock([(s * 0.010, 1.590, -0.288), (s * 0.080, 1.578, -0.290), (s * 0.138, 1.520, -0.250), (s * 0.146, 1.430, -0.235)], [0.020, 0.038, 0.030, 0.005], 0.75, (0, 0.2, -1), 14) for s in (-1, 1)], k=0.004)
    m.add(ta, EXTRA2, "head", 0.0080, 760, crease=50)
    jaw_ = [S_ for S_ in (strand(C, R, ((a, -6, 1.00), (a - 4 * (1 if a > 0 else -1), -30, 1.05), (a - 10 * (1 if a > 0 else -1), -52, 1.07)), [0.026, 0.040, 0.010], 0.5) for a in (74, 96, 118, -74, -96, -118))]
    m.add(U(*jaw_, k=0.006), HAIR, "head", 0.0095, 700, tone=clumps(jaw_, 0.10, 4, 0.92), crease=50)
    m.add(tor((0.320, 1.600, 0.012), 0.030, 0.0080, "x").sym(), BRASS, "head", 0.0065, 260)
    m.bake().save()


# ------------------------------------------------------------------ Wrecker
def wrecker():
    """A gaunt salvage raider: caped oilskin, drooping hat, scarf up to the eyes."""
    m = person("wrecker", body_joints(sh=(0.250, 1.300), elbow=1.085, hand=0.825, wrist_x=0.290, hip=(0.12, 0.78), knee=0.44, neck=1.470, chest=1.02, hips=0.84,
                                     extra={"tail": ("hips", (0, 0.92, 0.12)), "scarf": ("chest", (0.10, 1.42, 0.12))}))
    fold = lambda a, y: 0.018 * sm(0.95, 0.40, y) * np.cos(a * 7 + 0.6)
    rows = [(0.34, 0.330, 0.300, 0.040), (0.55, 0.292, 0.258, 0.026), (0.78, 0.246, 0.208, 0.010), (0.94, 0.216, 0.176, 0.0), (1.08, 0.224, 0.172), (1.22, 0.242, 0.172), (1.305, 0.232, 0.154, 0.006), (1.375, 0.172, 0.124, 0.012), (1.425, 0.106, 0.094, 0.014)]
    solid = loft(rows, 0.02, 2.2, fold)
    gap = lambda y: np.where(y > 0.98, -0.03, -0.02 + 0.13 * sm(0.92, 0.36, y))
    opening = F(lambda p: np.maximum(np.abs(p[:, 0] - 0.015) - gap(p[:, 1]), p[:, 2]))
    vent = F(lambda p: np.maximum(np.abs(p[:, 0]) - 0.04 * sm(0.80, 0.4, p[:, 1]), np.maximum(-p[:, 2], p[:, 1] - 0.80)))
    skirt = coat_skin(leg=0.55, tail=0.6, top=0.94, low=0.48, up=(0.86, 1.0))
    m.add(both(cut(cut(solid.shell(0.028), opening, 0.010), vent, 0.008), rags(0.365, 0.060, 8, 0.7)), COAT, skirt, 0.0135, 2200, tone=lambda p: 0.80 + 0.22 * sm(0.4, 1.3, p[:, 1]))
    edge = both(both(solid.grow(0.010), outline([(0.030, 1.38), (0.085, 1.38), (0.082, 0.95), (0.030, 0.95)])), front(0.0))
    m.add(cut(edge, solid.grow(-0.012)), COAT, "chest", 0.0095, 320, crease=30, tone=lambda p: 1.18 + 0 * p[:, 0])
    buttons(m, solid.grow(0.010), [(0.056, y) for y in (1.17, 1.08, 0.99)], 0.0165)
    # Shoulder cape.
    ca = loft([(1.03, 0.350, 0.292, 0.012), (1.15, 0.334, 0.262, 0.006), (1.27, 0.306, 0.216, 0.004), (1.37, 0.222, 0.160, 0.010), (1.435, 0.136, 0.122, 0.014)], 0.012, 2.1, lambda a, y: 0.012 * np.cos(a * 6 + 0.8) * sm(1.35, 1.05, y))
    capeskin = lambda p: (lambda t: {"arm_r": t * (p[:, 0] > 0), "arm_l": t * (p[:, 0] <= 0), "chest": 1 - t})(0.45 * sm(0.18, 0.32, np.abs(p[:, 0])) * sm(1.34, 1.14, p[:, 1]))
    m.add(both(cut(ca, ca.grow(-0.026)), rags(1.050, 0.055, 9, 0.2)), COAT, capeskin, 0.0118, 1900, tone=lambda p: 0.96 + 0.12 * sm(1.05, 1.35, p[:, 1]))
    shirt = loft([(0.92, 0.18, 0.14), (1.20, 0.20, 0.14), (1.38, 0.13, 0.10, 0.012)], 0.02, 2.2)
    m.add(shirt, SHIRT, "chest", 0.0150, 240)
    # Belt, cartridge box, powder horn.
    belt = both(solid.grow(0.016), band(0.905, 0.960), k=0.005)
    m.add(cut(belt, solid.grow(-0.012)), LEATHER, "hips", 0.0108, 460)
    buckle(m, belt, 0.932, 0.042, 0.036)
    m.add(box((-0.215, 0.880, -0.090), (0.052, 0.050, 0.036), 0.012, (0, 40, 0)), LEATHER, "hips", 0.0092, 260, tone=lambda p: 1.25 + 0 * p[:, 0])
    m.add(lock([(0.235, 0.930, -0.060), (0.268, 0.850, -0.075), (0.258, 0.760, -0.110), (0.215, 0.700, -0.150)], [0.016, 0.040, 0.034, 0.010], n=14), TRIM, "hips", 0.0090, 360)
    m.add(tor((0.262, 0.875, -0.070), 0.036, 0.0075, "y", (0, 0, 16)), BRASS, "hips", 0.0065, 180)
    legs(m, 0.12, 0.44, 0.84, 0.112, 0.092, end=0.38)
    boots(m, 0.12, 0.44, 1.02, top=0.50, strap=True)
    m.add(ell((0, 0.86, 0), (0.180, 0.120, 0.140)), PANTS, "hips", 0.0165, 220)
    # Long arms, gloved.
    ax = 0.290
    arms(m, (0.250, 1.300), (0.276, 1.085), (ax, 0.945), (0.086, 0.074, 0.076), COAT, 460)
    m.add(rev((ax, 0, 0), [(0.058, 0.910), (0.086, 0.905), (0.098, 0.985), (0.088, 0.992), (0.062, 0.982)], 0.005), COAT, "fore_r", 0.0095, 320, mirror=True, group="arm", tone=lambda p: 1.2 + 0 * p[:, 0])
    m.add(cap((ax, 0.96, 0), (ax, 0.90, 0), 0.046, 0.040), DARK, "fore_r", 0.0105, 120, mirror=True, group="arm", tone=lambda p: 1.8 + 0 * p[:, 0])
    hands(m, (ax, 0.830), right="fist", left="loose", s=1.0, slot=DARK)
    # Head.
    cy = 1.755
    skull = head_shape(cy, w=0.93, jaw=0.92, cheek=0.90, nose=1.25, nose_w=0.80, neck=(1.40, 0.074), long=1.04)
    add_head(m, skull, cy, lo=1.38)
    C, R = scalp(cy, 0.93)
    dome = ell(C, R)
    mask = both(U(skull, ell((0, cy - 0.10, -0.02), (0.235, 0.165, 0.245)), k=0.02).grow(0.026), band(1.47, cy - 0.072, (0, 0.10)), k=0.010).plus(lambda p: -0.007 * np.sin(p[:, 1] * 78 + np.abs(p[:, 0]) * 38))
    m.add(cut(mask, skull.grow(-0.015)), ACCENT, "head", 0.0110, 1000, tone=lambda p: 0.86 + 0.14 * sm(1.5, 1.68, p[:, 1]))
    m.add(tor((0, 1.452, 0.012), 0.112, 0.040, "y", (6, 0, 0)).plus(lambda p: -0.006 * np.sin(np.arctan2(p[:, 0], p[:, 2]) * 9 + p[:, 1] * 60)), ACCENT, "chest", 0.0105, 520)
    m.ribbon([(0.085, 1.450, 0.085), (0.150, 1.420, 0.180), (0.165, 1.330, 0.255), (0.200, 1.220, 0.310), (0.190, 1.120, 0.350)], [0.026, 0.044, 0.050, 0.050, 0.034], (0.4, 0.4, 1), ACCENT, "scarf", 0.013, 15)
    lank = [strand(C, R, ((a, 20, 1.0), (a, -8, 1.10), (a + 2, -36, 1.16), (a - 3, -58, 1.42 + 0.06 * (k % 2))), [0.036, 0.052, 0.036, 0.004], 0.5) for k, a in enumerate((70, 92, 116, 142, 168, 194, 220, 246, 268, 290))]
    m.add(U(*lank, k=0.005), HAIR, "head", 0.0108, 1100, tone=clumps(lank, 0.10, 5, 0.95), crease=50)
    y = 1.905
    seat = lambda f: f.rot((11, 0, -4), (0, y, 0.02))
    droop = lambda a, r: -0.085 * sm(0.28, 0.52, r) + 0.045 * sm(0.30, 0.52, r) * np.cos(a * 2 + 0.6) + 0.012 * sm(0.36, 0.52, r) * np.cos(a * 5)
    brim = rev((0, y, 0.02), [(0.24, -0.012), (0.500, -0.010), (0.512, 0.002), (0.500, 0.012), (0.24, 0.014)], 0.005, None, (1, 1.04), droop)
    dent = lambda a, r: -0.045 * np.exp(-(r * np.cos(a) / 0.080) ** 2) * sm(0.24, 0.08, r)
    crown = rev((0, y, 0.02), [(0, 0.215), (0.13, 0.212), (0.205, 0.190), (0.236, 0.110), (0.272, 0.0), (0, 0.0)], 0.008, None, (1, 1.04), dent)
    m.add(seat(cut(U(brim, crown, k=0.016), dome.grow(0.010))), TOP, "head", 0.0100, 3200, crease=60, tone=lambda p: 0.90 + 0.14 * sm(1.86, 2.08, p[:, 1]))
    m.add(seat(rev((0, y, 0.02), [(0.24, 0.012), (0.278, 0.012), (0.264, 0.058), (0.24, 0.058)], 0.004, None, (1, 1.04))), LEATHER, "head", 0.0088, 420)
    m.add(seat(lock([(0.262, y + 0.030, 0.04), (0.310, y + 0.130, 0.10), (0.290, y + 0.230, 0.20)], [0.008, 0.032, 0.004], 0.25, (1, 0.1, 0.2), 12)), DARK, "head", 0.0080, 240, tone=lambda p: 1.8 + 0 * p[:, 0])
    m.bake().save()


# ------------------------------------------------------------------ Captain Redmane
def redmane():
    """Terror of the Redsails: a lion's mane of red hair and a coat to match."""
    m = person("redmane", body_joints(sh=(0.305, 1.235), elbow=1.030, hand=0.768, wrist_x=0.345, hip=(0.135, 0.74),
                                     extra={"tail": ("hips", (0, 0.86, 0.12)), "beard": ("head", (0, 1.58, -0.20)), "mane": ("head", (0, 1.62, 0.18))}))
    fold = lambda a, y: 0.022 * sm(0.86, 0.40, y) * np.cos(a * 8 + 0.4)
    rows = [(0.36, 0.392, 0.356, 0.045), (0.55, 0.352, 0.312, 0.030), (0.74, 0.292, 0.244, 0.012), (0.88, 0.250, 0.200, 0.0), (1.00, 0.262, 0.202, -0.002), (1.12, 0.292, 0.208), (1.215, 0.296, 0.190, 0.004), (1.295, 0.232, 0.152, 0.010), (1.350, 0.130, 0.108, 0.014)]
    solid = loft(rows, 0.02, 2.2, fold)
    gap = lambda y: np.where(y > 0.9, 0.020 + 0.100 * sm(0.92, 1.30, y), 0.020 + 0.18 * sm(0.88, 0.40, y))
    opening = F(lambda p: np.maximum(np.abs(p[:, 0]) - gap(p[:, 1]), p[:, 2]))
    vent = F(lambda p: np.maximum(np.abs(p[:, 0]) - 0.045 * sm(0.80, 0.4, p[:, 1]), np.maximum(-p[:, 2], p[:, 1] - 0.80)))
    skirt = coat_skin(leg=0.60, tail=0.62, top=0.88, low=0.46)
    m.add(cut(cut(solid.shell(0.032), opening, 0.010), vent, 0.008), COAT, skirt, 0.0138, 2500, tone=lambda p: 0.82 + 0.22 * sm(0.4, 1.2, p[:, 1]))
    rimmed = cut(cut(solid.grow(0.008).shell(0.046), opening, 0.006), vent, 0.006)
    m.add(both(rimmed, band(0.385, 0.430), k=0.003), TRIM, skirt, 0.0112, 760)
    side_ = F(lambda p: np.maximum(np.abs(np.abs(p[:, 0]) - gap(p[:, 1]) - 0.020) - 0.020, p[:, 2] + 0.02))
    m.add(both(both(solid.grow(0.008), side_), band(0.40, 0.90)) - solid.grow(-0.010), TRIM, skirt, 0.0100, 900)
    m.add(both(cut(cut(solid.grow(-0.024).shell(0.020), opening, 0.006), vent, 0.006), below(0.84)), DARK, skirt, 0.0138, 460)
    lap = both(both(solid.grow(0.017), outline([(0.026, 0.955), (0.110, 1.300), (0.160, 1.365), (0.240, 1.262), (0.178, 1.232), (0.200, 1.165), (0.080, 0.99)]).sym(), k=0.004), front(-0.02))
    m.add(cut(lap, solid.grow(-0.02)), TRIM, "chest", 0.0092, 900, crease=30)
    buttons(m, solid.grow(0.004), [(s_ * x, y) for s_ in (-1, 1) for (x, y) in ((0.205, 1.120), (0.182, 1.040), (0.155, 0.965))], 0.0215)
    # Black shirt, white cravat, sash with two pistols.
    m.add(loft([(0.80, 0.215, 0.172), (1.00, 0.232, 0.178), (1.16, 0.255, 0.180), (1.26, 0.21, 0.140, 0.008), (1.345, 0.115, 0.100, 0.014)], 0.02, 2.2), SHIRT, "chest", 0.0140, 420)
    frill = U(*[lock([(x * 0.4, 1.330, -0.115), (x, 1.250, -0.200), (x * 1.5, 1.150 - 0.02 * k, -0.225)], [0.024, 0.034, 0.020], 0.45, (x * 3, 0.2, -1), 10) for k, x in enumerate((-0.045, 0.0, 0.045))], k=0.004)
    m.add(frill, WHITE, "chest", 0.0088, 520)
    sash = both(solid.grow(0.024), band(0.800, 0.905), k=0.008).plus(lambda p: -0.006 * np.sin(p[:, 1] * 115 + p[:, 0] * 9))
    m.add(cut(sash, solid.grow(-0.01)), ACCENT, "hips", 0.0110, 760)
    belt = both(solid.grow(0.036), band(0.830, 0.882), k=0.005)
    m.add(cut(belt, solid), LEATHER, "hips", 0.0108, 520)
    buckle(m, belt, 0.856, 0.062, 0.052)
    for s_ in (1, -1):
        a = np.array(on(solid.grow(0.030), s_ * 0.135, 0.856))
        m.add(U(cap(tuple(a + (s_ * 0.030, -0.060, 0.0)), tuple(a + (-s_ * 0.010, 0.050, -0.012)), 0.014, 0.019), lock([tuple(a + (-s_ * 0.010, 0.050, -0.012)), tuple(a + (-s_ * 0.020, 0.088, -0.030)), tuple(a + (-s_ * 0.005, 0.105, -0.060))], [0.019, 0.022, 0.024], n=8), k=0.01), EXTRA, "hips", 0.0080, 320)
        m.add(ell(tuple(a + (-s_ * 0.002, 0.108, -0.068)), 0.024), BRASS, "hips", 0.0075, 140)
    m.ribbon([(-0.245, 0.850, 0.120), (-0.300, 0.740, 0.170), (-0.300, 0.610, 0.200), (-0.335, 0.500, 0.230)], [0.020, 0.052, 0.058, 0.046], (-0.8, 0.1, 0.6), ACCENT, "tail", 0.014, 13)
    col = loft([(1.29, 0.198, 0.152, 0.014), (1.36, 0.180, 0.158, 0.022), (1.42, 0.210, 0.192, 0.036), (1.505, 0.272, 0.250, 0.054)], 0.004, 2.0)
    mouth = F(lambda p: np.maximum(np.abs(p[:, 0]) - 0.105 - 0.60 * np.maximum(p[:, 1] - 1.33, 0), p[:, 2] - 0.05))
    m.add(cut(col.shell(0.028), mouth, 0.012), COAT, "chest", 0.0110, 660)
    m.add(both(cut(col.grow(0.006).shell(0.040), mouth.grow(-0.004), 0.008), above(1.480)), TRIM, "chest", 0.0095, 520)
    # Epaulettes.
    sh = lambda p: {"chest": 0.45 + 0 * p[:, 0], "arm_r": 0.55 + 0 * p[:, 0]}
    m.add(ell((0.312, 1.322, 0.0), (0.118, 0.040, 0.108), (0, 0, -14)), BRASS, sh, 0.0095, 320, mirror=True)
    fr = rev((0.342, 1.290, 0.0), [(0.070, -0.080), (0.108, -0.085), (0.102, 0.006), (0.072, 0.006)], 0.004, (0, 0, -16))
    m.add(ripple(fr, (0.342, 0, 0), 26, 0.0045), BRASS, sh, 0.0072, 1200, mirror=True, tone=lambda p: 0.86 + 0 * p[:, 0])
    m.add(ell((0, 0.78, 0.0), (0.216, 0.130, 0.172)), PANTS, "hips", 0.016, 240)
    legs(m, 0.135)
    boots(m, 0.135, s=1.06, top=0.47)
    ax = 0.345
    arms(m, (0.305, 1.235), (0.335, 1.030), (ax, 0.895), (0.100, 0.086, 0.088))
    cuff = rev((ax, 0, 0), [(0.070, 0.860), (0.108, 0.852), (0.130, 0.975), (0.116, 0.984), (0.088, 0.965)], 0.005)
    m.add(cuff, TRIM, "fore_r", 0.0098, 380, mirror=True, group="arm")
    m.add(ell((ax + 0.120, 0.928, -0.032), 0.016) | ell((ax + 0.120, 0.928, 0.032), 0.016), BRASS, "fore_r", 0.0065, 100, mirror=True, group="arm")
    m.add(rev((ax, 0, 0), [(0.030, 0.836), (0.070, 0.828), (0.076, 0.90), (0.040, 0.90)], 0.006).plus(lambda p: 0.004 * np.sin(np.arctan2(p[:, 0] - ax, p[:, 2]) * 11)), WHITE, "fore_r", 0.0088, 320, mirror=True, group="arm")
    hands(m, (ax, 0.770), right="fist", left="loose", s=1.10)
    # Head, sized for the tricorn from make_gear.py.
    cy = 1.675
    add_head(m, head_shape(cy, w=1.0, jaw=1.10, chin=1.2, cheek=1.0, nose=1.42, nose_w=1.0, nose_up=-0.008, neck=(1.32, 0.096)), cy)
    C, R = scalp(cy)
    dome = ell(C, R)
    S = lambda *rows_, r, flat=0.6: strand(C, R, rows_, r, flat)
    m.add(both(dome.grow(0.016), above(1.70, (0, -0.95)), k=0.02), HAIR, "head", 0.0130, 520, tone=lambda p: 0.74 + 0 * p[:, 0])
    hang = lambda p: (lambda t: {"mane": t, "head": 1 - t})(0.8 * sm(1.66, 1.30, p[:, 1]))
    mane = []
    for k, a in enumerate((66, 80, 96, 112, 130, 148, 166, 184, 202, 220, 238, 256, 272, 286)):
        w = (0.0, 0.10, 0.04, 0.14)[k % 4]
        s_ = 1 if a < 180 else -1
        mane.append(S((a, 22, 1.0), (a + s_ * 3, 0, 1.30 + w * 0.4), (a + s_ * 2, -24, 1.62 + w), (a - s_ * 3, -44, 1.78 + w), (a - s_ * 8, -56, 2.12 + w), r=[0.050, 0.092, 0.088, 0.060, 0.004]))
    m.add(U(*mane, k=0.008), HAIR, hang, 0.0118, 3400, tone=clumps(mane, 0.12, 5, 0.98, lambda p: 0.18 * sm(1.40, 1.15, p[:, 1])), crease=50)
    sway = lambda p: (lambda t: {"beard": t, "head": 1 - t})(0.9 * sm(1.60, 1.40, p[:, 1]))
    bd = [ell((0, 1.505, -0.185), (0.190, 0.110, 0.105))]
    for k, x in enumerate((-0.200, -0.140, -0.080, 0.080, 0.140, 0.200)):
        e = abs(x)
        bd.append(lock([(x, 1.560, -0.232 + e * 0.40), (x * 1.20, 1.460, -0.292 + e * 0.46), (x * 1.18, 1.340, -0.300 + e * 0.40), (x * 0.95 + 0.012 * (-1) ** k, 1.235 + e * 0.45, -0.282 + e * 0.34)], [0.042, 0.060, 0.042, 0.004], 0.62, (x * 2.2, 0, -1), 13))
    m.add(U(U(bd[0], bd[0], k=0.0), *bd[1:], k=0.008), HAIR, sway, 0.0105, 1700, tone=clumps(bd, 0.10, 4, 0.96), crease=50)
    br = braid([(0, 1.480, -0.300), (0.004, 1.360, -0.335), (0, 1.230, -0.325), (0, 1.120, -0.315)], 0.062, 9, (1, 0, 0), 0.78)
    m.add(U(*br, k=0.006), HAIR, sway, 0.0098, 760, tone=clumps(br, 0.10, 3, 1.08), crease=50)
    m.add(tor((0, 1.105, -0.315), 0.032, 0.012, "y") | tor((0, 1.300, -0.332), 0.050, 0.011, "y"), BRASS, sway, 0.0070, 420)
    m.add(lock([(0, 1.100, -0.315), (0.006, 1.060, -0.318), (0, 1.010, -0.310)], [0.022, 0.030, 0.004], n=8), HAIR, "beard", 0.0085, 160)
    tash = [lock([(s_ * 0.006, 1.606, -0.312), (s_ * 0.070, 1.602, -0.328), (s_ * 0.145, 1.555, -0.300), (s_ * 0.215, 1.520, -0.255), (s_ * 0.262, 1.548, -0.215)], [0.020, 0.036, 0.030, 0.018, 0.004], 0.8, (0, 0.2, -1), 16) for s_ in (-1, 1)]
    m.add(U(*tash, k=0.004), HAIR, "head", 0.0088, 860, tone=lambda p: 1.10 + 0 * p[:, 0])
    m.add(U(*[lock([(s_ * 0.036, cy + 0.070, -0.268), (s_ * 0.105, cy + 0.108, -0.272), (s_ * 0.185, cy + 0.108, -0.220)], [0.020, 0.024, 0.005], 0.8, (0, 0, -1), 10) for s_ in (-1, 1)]), HAIR, "head", 0.0078, 420, tone=lambda p: 0.8 + 0 * p[:, 0])
    scar = lock([(0.150, cy + 0.075, -0.60), (0.140, cy - 0.02, -0.60), (0.158, cy - 0.105, -0.60)], [0.004, 0.0065, 0.003], n=8)
    m.add(both(both(head_shape(cy, w=1.0, jaw=1.10, chin=1.2, nose=0, neck=None).grow(0.0028), F(lambda p: scar(np.stack((p[:, 0], p[:, 1], np.full(len(p), -0.60)), 1)))), front(-0.05)), LEATHER, "head", 0.0055, 160, tone=lambda p: 1.5 + 0 * p[:, 0])
    m.add(tor((-0.298, 1.600, 0.012), 0.028, 0.0070, "x"), BRASS, "head", 0.0060, 200)
    m.bake().save()


# ------------------------------------------------------------------ Ollie
def ollie():
    """Deckhand: round, cheerful, knitted hat, jumper sleeves pushed up."""
    m = person("ollie", body_joints(sh=(0.270, 1.120), elbow=0.935, hand=0.695, wrist_x=0.312, hip=(0.128, 0.62), knee=0.36, neck=1.270, chest=0.86, hips=0.68,
                                   extra={"tail": ("hips", (0, 0.74, 0.12)), "bob": ("head", (0, 1.93, 0.05))}))
    rows = [(0.60, 0.282, 0.250, -0.004), (0.74, 0.300, 0.272, -0.018), (0.88, 0.292, 0.258, -0.018), (1.00, 0.276, 0.218, -0.006), (1.105, 0.262, 0.180, 0.004), (1.175, 0.200, 0.144, 0.010), (1.225, 0.120, 0.102, 0.012)]
    body = loft(rows, 0.02, 2.15)
    m.add(ripple(body, (0, 0, 0), 30, 0.0022), COAT, "chest", 0.0125, 1700, tone=lambda p: 0.9 + 0.1 * sm(0.6, 1.1, p[:, 1]))
    m.add(both(both(body.grow(0.004), band(0.965, 1.010)), F(lambda p: p[:, 1] * 0 - 1)) | both(body.grow(0.004), band(0.930, 0.944)) | both(body.grow(0.004), band(1.031, 1.045)), TRIM, "chest", 0.0088, 1000)
    m.add(tor((0, 1.232, 0.012), 0.104, 0.034, "y", (4, 0, 0)).plus(lambda p: 0.0035 * np.cos(np.arctan2(p[:, 0], p[:, 2]) * 24)), COAT, "chest", 0.0088, 700, tone=lambda p: 1.12 + 0 * p[:, 0])
    m.add(both(body.grow(0.012), band(0.600, 0.655), k=0.006).plus(lambda p: 0.0035 * np.cos(np.arctan2(p[:, 0], p[:, 2]) * 34)), COAT, "hips", 0.0092, 760, tone=lambda p: 1.12 + 0 * p[:, 0])
    # Braces, trousers and boots.
    m.add(ell((0, 0.635, 0.0), (0.268, 0.130, 0.228)), PANTS, "hips", 0.016, 260)
    legs(m, 0.128, 0.36, 0.62, 0.134, 0.116, end=0.31)
    boots(m, 0.128, 0.36, 1.0, top=0.37, strap=False)
    m.add(cut(both(body.grow(0.020), band(0.655, 0.700, (0.04, 0)), k=0.005), body.grow(-0.01)), LEATHER, "hips", 0.0108, 460)
    m.add(box((-0.285, 0.625, -0.060), (0.036, 0.070, 0.058), 0.016, (0, 12, -6)), LEATHER, "hips", 0.0100, 260, tone=lambda p: 1.2 + 0 * p[:, 0])
    ax = 0.312
    f = arms(m, (0.270, 1.120), (0.300, 0.935), (ax, 0.885), (0.094, 0.082, 0.078), COAT, 420)
    m.add(rev((0.306, 0, 0), [(0.060, 0.862), (0.094, 0.858), (0.098, 0.905), (0.062, 0.910)], 0.007), COAT, "fore_r", 0.0095, 300, mirror=True, group="arm", tone=lambda p: 1.12 + 0 * p[:, 0])
    arms(m, (0.304, 0.93), (0.306, 0.900), (ax, 0.788), (0.060, 0.060, 0.047), SKIN, 300, 0.0, 0.0105)
    hands(m, (ax, 0.700), right="fist", left="loose", s=1.0)
    # A caulking hammer.
    m.add(cap((ax, 0.700, 0.090), (ax, 0.700, -0.250), 0.0155, 0.0140), EXTRA, "hand_r", 0.0080, 240, group="arm")
    m.add(cyl((ax, 0.700, -0.265), 0.036, 0.088, 0.008, "y"), EXTRA, "hand_r", 0.0082, 260, group="arm", tone=lambda p: 0.72 + 0 * p[:, 0])
    m.add(tor((ax, 0.765, -0.265), 0.036, 0.008, "y") | tor((ax, 0.635, -0.265), 0.036, 0.008, "y"), STEEL, "hand_r", 0.0070, 300, group="arm")
    cy = 1.555
    add_head(m, head_shape(cy, w=1.03, jaw=1.06, cheek=1.22, nose=0.95, nose_w=1.15, neck=(1.20, 0.088)), cy, lo=1.18)
    C, R = scalp(cy, 1.03)
    dome = ell(C, R)
    m.add(both(dome.grow(0.014), above(1.56, (0, -0.95)), k=0.02), HAIR, "head", 0.0130, 460, tone=lambda p: 0.8 + 0 * p[:, 0])
    tuft = [strand(C, R, ((a, 32, 1.02), (a + 7, 18, 1.15), (a + 13, -2 if abs(a) < 60 else -22, 1.15)), [0.030, 0.046, 0.005]) for a in (-66, -44, -22, 0, 22, 46, 68)] + \
           [strand(C, R, ((a, 12, 1.0), (a, -12, 1.13), (a, -40 + 7 * (k % 2), 1.22)), [0.040, 0.064, 0.005]) for k, a in enumerate((94, 120, 146, 172, 198, 224, 250, 274))]
    m.add(U(*tuft, k=0.005), HAIR, "head", 0.0100, 1300, tone=clumps(tuft, 0.10, 5, 0.98), crease=50)
    hat = both(U(dome.grow(0.048), ell((0, cy + 0.24, 0.05), (0.200, 0.160, 0.200)), k=0.05), above(cy + 0.135, (0, -0.22)), k=0.02)
    m.add(ripple(cut(hat, dome.grow(0.010)), (0, 0, 0.03), 30, 0.0034), TOP, "head", 0.0100, 2200, tone=lambda p: 0.9 + 0.12 * sm(1.7, 1.95, p[:, 1]))
    m.add(ripple(cut(both(dome.grow(0.066), band(cy + 0.112, cy + 0.180, (0, -0.22)), k=0.010), dome.grow(0.010)), (0, 0, 0.03), 34, 0.0040), TRIM, "head", 0.0092, 1300)
    m.add(ell((0, 1.965, 0.055), 0.062).plus(lambda p: 0.006 * np.sin(p[:, 0] * 110) * np.sin(p[:, 1] * 110) * np.sin(p[:, 2] * 110)), TRIM, "bob", 0.0082, 460)
    m.bake().save()


CAST = (redsail, raider_b, raider_c, wrecker, redmane, ollie)

if __name__ == "__main__":
    bpy.ops.wm.read_factory_settings(use_empty=True)
    if "--only" in sys.argv:
        for name in sys.argv[sys.argv.index("--only") + 1].split(","):
            globals()[name]()
    else:
        for f in CAST:
            f()
    print("FOES DONE")
